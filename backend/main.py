from fastapi import FastAPI, HTTPException, Depends, status, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from fastapi.staticfiles import StaticFiles
from sqlalchemy.orm import Session
from typing import List, Optional
import uvicorn
import logging
import os
import shutil
import re
import logging

logger = logging.getLogger("uvicorn.error")

from database import get_db, engine
import models, schemas, crud, auth, matching

models.Base.metadata.create_all(bind=engine)

app = FastAPI(title="PlayBuddy API", version="1.0.0")

os.makedirs("uploads", exist_ok=True)
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

import time
from fastapi import Request

@app.middleware("http")
async def log_requests(request: Request, call_next):
    start_time = time.time()
    response = await call_next(request)
    process_time = time.time() - start_time
    logger.info(f"Method: {request.method} Path: {request.url.path} Status: {response.status_code} Time: {process_time:.4f}s")
    return response

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

security = HTTPBearer()

def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: Session = Depends(get_db)
):
    token = credentials.credentials
    user_id = auth.verify_token(token)
    if not user_id:
        raise HTTPException(status_code=401, detail="Invalid token")
    user = crud.get_user(db, user_id)
    if not user:
        raise HTTPException(status_code=401, detail="User not found")
        
    from datetime import datetime, timedelta
    if not user.last_active or user.last_active.replace(tzinfo=None) < datetime.utcnow() - timedelta(minutes=5):
        user.last_active = datetime.utcnow()
        db.commit()
        db.refresh(user)
        
    return user


# ─── AUTH ───────────────────────────────────────────────────────────────────

@app.post("/auth/register", response_model=schemas.TokenResponse)
def register(user: schemas.UserCreate, db: Session = Depends(get_db)):
    if user.age and user.age < 18:
        raise HTTPException(status_code=400, detail="Must be 18 or older")
    if len(user.password) < 8 or not re.search(r"[A-Z]", user.password) or not re.search(r"[a-z]", user.password) or not re.search(r"[0-9]", user.password) or not re.search(r"[!@#$%^&*(),.?:{}|<>]", user.password):
        raise HTTPException(status_code=400, detail="Password must be at least 8 chars, with uppercase, lowercase, number, and special character")
    
    if crud.get_user_by_email(db, user.email):
        raise HTTPException(status_code=400, detail="Email already registered")
        
    try:
        new_user = crud.create_user(db, user)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
        
    token = auth.create_token(new_user.id)
    return {"token": token, "user": new_user}

@app.post("/auth/login", response_model=schemas.TokenResponse)
def login(creds: schemas.LoginRequest, db: Session = Depends(get_db)):
    user = crud.authenticate_user(db, creds.email, creds.password)
    if not user:
        raise HTTPException(status_code=401, detail="Invalid credentials")
    token = auth.create_token(user.id)
    return {"token": token, "user": user}

@app.post("/auth/forgot-password")
def forgot_password(email: str, db: Session = Depends(get_db)):
    # Placeholder: In a real app, this would send an email with a reset link
    user = crud.get_user_by_email(db, email)
    if not user:
        raise HTTPException(status_code=404, detail="Email not found")
    return {"message": "Password reset instructions sent to your email."}


# ─── USERS ───────────────────────────────────────────────────────────────────

@app.get("/users/search", response_model=List[schemas.UserOut])
def search_users(q: Optional[str] = None, db: Session = Depends(get_db), _=Depends(get_current_user)):
    return crud.search_users(db, q)

@app.get("/users/me", response_model=schemas.UserOut)
def get_me(current_user=Depends(get_current_user)):
    logger.info(f"API /users/me called. Returning data for user_id: {current_user.id}")
    return current_user

@app.put("/users/me", response_model=schemas.UserOut)
def update_me(update: schemas.UserUpdate, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return crud.update_user(db, current_user.id, update)

@app.post("/users/me/avatar")
def upload_avatar(file: UploadFile = File(...), db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    file_location = f"uploads/{current_user.id}_{file.filename}"
    with open(file_location, "wb+") as file_object:
        shutil.copyfileobj(file.file, file_object)
    url = f"/uploads/{current_user.id}_{file.filename}"
    crud.update_user(db, current_user.id, schemas.UserUpdate(avatar_url=url))
    return {"avatar_url": url}

@app.get("/users/me/buddies", response_model=List[schemas.UserOut])
def get_buddies(q: Optional[str] = None, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return crud.get_buddies(db, current_user.id, q)

@app.get("/users/me/chats", response_model=List[schemas.SessionOut])
def get_my_chats(db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return crud.get_my_chats(db, current_user.id)

@app.get("/users/{user_id}", response_model=schemas.UserOut)
def get_user(user_id: int, db: Session = Depends(get_db), _=Depends(get_current_user)):
    user = crud.get_user(db, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user

# ─── BUDDIES ─────────────────────────────────────────────────────────────────

@app.post("/buddy/request/{user_id}", response_model=schemas.BuddyRequestOut)
def send_buddy_request(user_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    if user_id == current_user.id:
        raise HTTPException(status_code=400, detail="Cannot send request to yourself")
    return crud.send_buddy_request(db, current_user.id, user_id)

@app.post("/buddy/accept/{request_id}", response_model=schemas.BuddyRequestOut)
def accept_buddy_request(request_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    req = crud.update_buddy_request(db, request_id, current_user.id, "accepted")
    if not req:
        raise HTTPException(status_code=404, detail="Request not found")
    return req

@app.post("/buddy/reject/{request_id}", response_model=schemas.BuddyRequestOut)
def reject_buddy_request(request_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    req = crud.update_buddy_request(db, request_id, current_user.id, "rejected")
    if not req:
        raise HTTPException(status_code=404, detail="Request not found")
    return req

@app.get("/buddy/requests", response_model=List[schemas.BuddyRequestOut])
def get_incoming_buddy_requests(db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return crud.get_buddy_requests(db, current_user.id)

@app.get("/buddy/status/{user_id}")
def get_buddy_status(user_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    """Returns buddy relationship status: none | pending_sent | pending_received | accepted"""
    status = crud.get_buddy_status(db, current_user.id, user_id)
    return {"status": status}

@app.get("/users/match/suggestions", response_model=List[schemas.UserOut])
def get_match_suggestions(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    return matching.get_similar_players(db, current_user)


# ─── SESSIONS ────────────────────────────────────────────────────────────────

@app.get("/sessions", response_model=List[schemas.SessionOut])
def list_sessions(
    sport: Optional[str] = None,
    city: Optional[str] = None,
    skill_level: Optional[str] = None,
    db: Session = Depends(get_db),
    _=Depends(get_current_user)
):
    return crud.get_sessions(db, sport=sport, city=city, skill_level=skill_level)

@app.post("/sessions", response_model=schemas.SessionOut, status_code=201)
def create_session(
    session: schemas.SessionCreate,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    return crud.create_session(db, session, current_user.id)

@app.get("/sessions/{session_id}", response_model=schemas.SessionOut)
def get_session(session_id: int, db: Session = Depends(get_db), _=Depends(get_current_user)):
    s = crud.get_session(db, session_id)
    if not s:
        raise HTTPException(status_code=404, detail="Session not found")
    return s

@app.delete("/sessions/{session_id}", status_code=204)
def delete_session(session_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    crud.delete_session(db, session_id, current_user.id)

@app.post("/sessions/{session_id}/complete", response_model=schemas.SessionOut)
def complete_session(session_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    try:
        s = crud.complete_session(db, session_id, current_user.id)
        if not s:
            raise HTTPException(status_code=404, detail="Session not found")
        return s
    except ValueError as e:
        raise HTTPException(status_code=403, detail=str(e))

@app.post("/sessions/direct/{buddy_id}", response_model=schemas.SessionOut)
def start_direct_chat(buddy_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    if current_user.id == buddy_id:
        raise HTTPException(status_code=400, detail="Cannot chat with yourself")
    buddy = crud.get_user(db, buddy_id)
    if not buddy:
        raise HTTPException(status_code=404, detail="Buddy not found")
    try:
        return crud.start_direct_chat(db, current_user.id, buddy_id)
    except ValueError as e:
        raise HTTPException(status_code=403, detail=str(e))


# ─── PARTICIPANTS ─────────────────────────────────────────────────────────────

@app.post("/sessions/{session_id}/join", response_model=schemas.ParticipantOut)
def join_session(session_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    s = crud.get_session(db, session_id)
    if not s:
        raise HTTPException(status_code=404, detail="Session not found")
    return crud.join_session(db, session_id, current_user.id)

@app.post("/sessions/{session_id}/leave", status_code=204)
def leave_session(session_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    crud.leave_session(db, session_id, current_user.id)

@app.put("/sessions/{session_id}/participants/{user_id}", response_model=schemas.ParticipantOut)
def update_participant_status(
    session_id: int, user_id: int, update: schemas.ParticipantUpdate,
    db: Session = Depends(get_db), current_user=Depends(get_current_user)
):
    return crud.update_participant(db, session_id, user_id, update.status, current_user.id)

@app.get("/sessions/{session_id}/participants", response_model=List[schemas.ParticipantOut])
def get_participants(session_id: int, db: Session = Depends(get_db), _=Depends(get_current_user)):
    return crud.get_participants(db, session_id)


# ─── CHAT ─────────────────────────────────────────────────────────────────────

@app.get("/sessions/{session_id}/messages", response_model=List[schemas.MessageOut])
def get_messages(session_id: int, db: Session = Depends(get_db), _=Depends(get_current_user)):
    return crud.get_messages(db, session_id)

@app.post("/sessions/{session_id}/messages", response_model=schemas.MessageOut, status_code=201)
def send_message(
    session_id: int, msg: schemas.MessageCreate,
    db: Session = Depends(get_db), current_user=Depends(get_current_user)
):
    try:
        return crud.send_message(db, session_id, current_user.id, msg.content)
    except ValueError as e:
        raise HTTPException(status_code=403, detail=str(e))


# ─── RATINGS ─────────────────────────────────────────────────────────────────

@app.post("/ratings", response_model=schemas.RatingOut, status_code=201)
def submit_rating(rating: schemas.RatingCreate, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return crud.create_rating(db, rating, current_user.id)

@app.get("/users/{user_id}/ratings", response_model=List[schemas.RatingOut])
def get_user_ratings(user_id: int, db: Session = Depends(get_db), _=Depends(get_current_user)):
    return crud.get_ratings(db, user_id)


# ─── NOTIFICATIONS ────────────────────────────────────────────────────────────

@app.get("/notifications", response_model=List[schemas.NotificationOut])
def get_notifications(db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return crud.get_notifications(db, current_user.id)

@app.put("/notifications/{notif_id}/read", status_code=204)
def mark_read(notif_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    crud.mark_notification_read(db, notif_id, current_user.id)


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
