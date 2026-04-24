from sqlalchemy.orm import Session
from sqlalchemy import or_, and_
from passlib.hash import bcrypt
import models, schemas
from typing import Optional, List

# ─── USERS ───────────────────────────────────────────────────────────────────

def get_user(db: Session, user_id: int):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if user:
        # compute stats
        user.buddy_count = db.query(models.BuddyRequest).filter(
            models.BuddyRequest.status == "accepted",
            or_(models.BuddyRequest.sender_id == user_id, models.BuddyRequest.receiver_id == user_id)
        ).count()
        user.successful_meetings_count = db.query(models.Participant).filter(
            models.Participant.user_id == user_id,
            models.Participant.status == "accepted"
        ).count()
    return user

def get_user_by_email(db: Session, email: str):
    return db.query(models.User).filter(models.User.email == email).first()

def create_user(db: Session, user: schemas.UserCreate):
    # Reject duplicates phone
    if user.phone:
        existing = db.query(models.User).filter(models.User.phone == user.phone).first()
        if existing:
            raise ValueError("Phone number already registered")
            
    hashed = bcrypt.hash(user.password)
    db_user = models.User(
        name=user.name,
        last_name=user.last_name,
        email=user.email,
        hashed_password=hashed,
        phone=user.phone,
        age=user.age,
        gender=user.gender,
        city=user.city,
        address_area=user.address_area,
        address_street=user.address_street,
        address_state=user.address_state,
        address_country=user.address_country,
        availability=user.availability,
        preferred_sports=user.preferred_sports,
        skill_level=user.skill_level or "beginner"
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user

def authenticate_user(db: Session, email: str, password: str):
    user = get_user_by_email(db, email)
    if user and bcrypt.verify(password, user.hashed_password):
        return user
    return None

def update_user(db: Session, user_id: int, update: schemas.UserUpdate):
    user = get_user(db, user_id)
    for field, value in update.dict(exclude_none=True).items():
        setattr(user, field, value)
    db.commit()
    db.refresh(user)
    return user

def search_users(db: Session, query: str = None):
    q = db.query(models.User)
    if query:
        q = q.filter(models.User.name.ilike(f"%{query}%"))
    return q.all()

def is_buddy(db: Session, user1_id: int, user2_id: int):
    return db.query(models.BuddyRequest).filter(
        models.BuddyRequest.status == "accepted",
        or_(
            and_(models.BuddyRequest.sender_id == user1_id, models.BuddyRequest.receiver_id == user2_id),
            and_(models.BuddyRequest.sender_id == user2_id, models.BuddyRequest.receiver_id == user1_id)
        )
    ).first() is not None

def get_buddies(db: Session, user_id: int, query: str = None):
    # Get all accepted buddy requests
    requests = db.query(models.BuddyRequest).filter(
        models.BuddyRequest.status == "accepted",
        or_(models.BuddyRequest.sender_id == user_id, models.BuddyRequest.receiver_id == user_id)
    ).all()
    
    buddy_ids = []
    for r in requests:
        if r.sender_id == user_id:
            buddy_ids.append(r.receiver_id)
        else:
            buddy_ids.append(r.sender_id)
            
    q = db.query(models.User).filter(models.User.id.in_(buddy_ids))
    if query:
        q = q.filter(models.User.name.ilike(f"%{query}%"))
    return q.all()

def send_buddy_request(db: Session, sender_id: int, receiver_id: int):
    existing = db.query(models.BuddyRequest).filter(
        or_(
            and_(models.BuddyRequest.sender_id == sender_id, models.BuddyRequest.receiver_id == receiver_id),
            and_(models.BuddyRequest.sender_id == receiver_id, models.BuddyRequest.receiver_id == sender_id)
        )
    ).first()
    if existing:
        return existing
    req = models.BuddyRequest(sender_id=sender_id, receiver_id=receiver_id, status="pending")
    db.add(req)
    db.commit()
    db.refresh(req)
    # Notify receiver
    sender = get_user(db, sender_id)
    _create_notification(db, receiver_id, "Buddy Request", f"{sender.name} wants to be your buddy!", "buddy_request", sender_id)
    return req

def get_buddy_requests(db: Session, user_id: int):
    # incoming requests
    return db.query(models.BuddyRequest).filter(
        models.BuddyRequest.receiver_id == user_id,
        models.BuddyRequest.status == "pending"
    ).all()

def get_buddy_status(db: Session, current_user_id: int, other_user_id: int) -> str:
    """Returns: none | pending_sent | pending_received | accepted"""
    req = db.query(models.BuddyRequest).filter(
        or_(
            and_(models.BuddyRequest.sender_id == current_user_id, models.BuddyRequest.receiver_id == other_user_id),
            and_(models.BuddyRequest.sender_id == other_user_id, models.BuddyRequest.receiver_id == current_user_id)
        )
    ).first()
    if req is None:
        return "none"
    if req.status == "accepted":
        return "accepted"
    if req.sender_id == current_user_id:
        return "pending_sent"
    return "pending_received"

def update_buddy_request(db: Session, request_id: int, user_id: int, status: str):
    req = db.query(models.BuddyRequest).filter(models.BuddyRequest.id == request_id).first()
    if req and req.receiver_id == user_id:
        req.status = status
        db.commit()
        db.refresh(req)
        # Notify sender
        receiver = get_user(db, user_id)
        title = "Request Accepted" if status == "accepted" else "Request Declined"
        body = f"{receiver.name} accepted your buddy request!" if status == "accepted" else f"{receiver.name} declined your buddy request."
        _create_notification(db, req.sender_id, title, body, status, user_id)
    return req


# ─── SESSIONS ────────────────────────────────────────────────────────────────

def get_sessions(db: Session, sport=None, city=None, skill_level=None):
    q = db.query(models.Session).filter(
        models.Session.is_active == True,
        models.Session.sport != "Direct Message"
    )
    if sport:
        q = q.filter(models.Session.sport.ilike(f"%{sport}%"))
    if city:
        q = q.filter(models.Session.city.ilike(f"%{city}%"))
    if skill_level:
        q = q.filter(models.Session.skill_level == skill_level)
    sessions = q.order_by(models.Session.date_time.asc()).all()
    for s in sessions:
        s.participant_count = db.query(models.Participant).filter(
            models.Participant.session_id == s.id,
            models.Participant.status == "accepted"
        ).count()
    return sessions

def get_session(db: Session, session_id: int):
    s = db.query(models.Session).filter(models.Session.id == session_id).first()
    if s:
        s.participant_count = db.query(models.Participant).filter(
            models.Participant.session_id == s.id,
            models.Participant.status == "accepted"
        ).count()
    return s

def create_session(db: Session, session: schemas.SessionCreate, organizer_id: int):
    db_session = models.Session(**session.dict(), organizer_id=organizer_id)
    db.add(db_session)
    db.commit()
    db.refresh(db_session)
    db_session.participant_count = 0
    return db_session

def delete_session(db: Session, session_id: int, user_id: int):
    s = get_session(db, session_id)
    if s and s.organizer_id == user_id:
        s.is_active = False
        db.commit()

def complete_session(db: Session, session_id: int, organizer_id: int):
    s = db.query(models.Session).filter(models.Session.id == session_id).first()
    if not s:
        return None
    if s.organizer_id != organizer_id:
        raise ValueError("Only the organizer can complete the session")
    if s.is_completed:
        return s
    
    s.is_completed = True
    s.is_active = False # Deactivate for "Open" listings but keep for history
    
    # Increment counts for all accepted participants
    participants = db.query(models.Participant).filter(
        models.Participant.session_id == session_id,
        models.Participant.status == "accepted"
    ).all()
    
    for p in participants:
        user = db.query(models.User).filter(models.User.id == p.user_id).first()
        if user:
            user.successful_meetup_count += 1
            
    # Also increment for the organizer
    organizer = db.query(models.User).filter(models.User.id == s.organizer_id).first()
    if organizer:
        organizer.successful_meetup_count += 1
        
    db.commit()
    db.refresh(s)
    return s

def get_my_chats(db: Session, user_id: int):
    sessions = db.query(models.Session).outerjoin(models.Participant).filter(
        models.Session.is_active == True,
        or_(
            models.Session.organizer_id == user_id,
            and_(models.Participant.user_id == user_id, models.Participant.status == "accepted")
        )
    ).order_by(models.Session.date_time.desc()).all()
    
    unique_sessions = []
    seen = set()
    for s in sessions:
        if s.id not in seen:
            seen.add(s.id)
            s.participant_count = db.query(models.Participant).filter(
                models.Participant.session_id == s.id,
                models.Participant.status == "accepted"
            ).count()
            
            if s.sport == "Direct Message":
                other_user = None
                if s.organizer_id != user_id:
                    other_user = db.query(models.User).filter(models.User.id == s.organizer_id).first()
                else:
                    other_p = db.query(models.Participant).filter(
                        models.Participant.session_id == s.id,
                        models.Participant.user_id != user_id
                    ).first()
                    if other_p:
                        other_user = db.query(models.User).filter(models.User.id == other_p.user_id).first()
                if other_user:
                    s.title = other_user.name

            unique_sessions.append(s)
    return unique_sessions

def start_direct_chat(db: Session, current_user_id: int, buddy_id: int):
    if not is_buddy(db, current_user_id, buddy_id):
        raise ValueError("Not buddies")

    # ── Look for an existing DM in either direction ─────────────────────────
    existing = (
        db.query(models.Session)
        .join(models.Participant, models.Participant.session_id == models.Session.id)
        .filter(
            models.Session.sport == "Direct Message",
            models.Session.is_active == True,
            or_(
                and_(models.Session.organizer_id == current_user_id, models.Participant.user_id == buddy_id),
                and_(models.Session.organizer_id == buddy_id, models.Participant.user_id == current_user_id)
            )
        )
        .first()
    )

    if existing is not None:
        db.refresh(existing)
        # Populate session title with buddy's name for convenience
        buddy = db.query(models.User).filter(models.User.id == buddy_id).first()
        if buddy:
            existing.title = buddy.name
        existing.participant_count = 2 # Organizer + 1 Participant
        return existing

    # ── Create a new DM session ───────────────────────────────────────────────
    import datetime
    db_session = models.Session(
        title="Direct Message",
        sport="Direct Message",
        date_time=datetime.datetime.utcnow(),
        max_players=2,
        organizer_id=current_user_id,
        skill_level="beginner",
    )
    db.add(db_session)
    db.commit()
    db.refresh(db_session)

    p = models.Participant(session_id=db_session.id, user_id=buddy_id, status="accepted")
    db.add(p)
    db.commit()
    db.refresh(db_session)

    buddy = db.query(models.User).filter(models.User.id == buddy_id).first()
    if buddy:
        db_session.title = buddy.name
    db_session.participant_count = 2
    return db_session


# ─── PARTICIPANTS ─────────────────────────────────────────────────────────────

def join_session(db: Session, session_id: int, user_id: int):
    existing = db.query(models.Participant).filter(
        models.Participant.session_id == session_id,
        models.Participant.user_id == user_id
    ).first()
    if existing:
        return existing
    p = models.Participant(session_id=session_id, user_id=user_id, status="pending")
    db.add(p)
    db.commit()
    db.refresh(p)
    # notify organizer
    session = get_session(db, session_id)
    requester = get_user(db, user_id)
    _create_notification(db, session.organizer_id,
        f"Join Request", f"{requester.name} wants to join '{session.title}'",
        "join_request", session_id)
    return p

def leave_session(db: Session, session_id: int, user_id: int):
    p = db.query(models.Participant).filter(
        models.Participant.session_id == session_id,
        models.Participant.user_id == user_id
    ).first()
    if p:
        db.delete(p)
        db.commit()

def update_participant(db: Session, session_id: int, user_id: int, status: str, organizer_id: int):
    p = db.query(models.Participant).filter(
        models.Participant.session_id == session_id,
        models.Participant.user_id == user_id
    ).first()
    if p:
        p.status = status
        db.commit()
        db.refresh(p)
        session = get_session(db, session_id)
        _create_notification(db, user_id,
            f"Request {status.capitalize()}",
            f"Your request to join '{session.title}' was {status}",
            status, session_id)
    return p

def get_participants(db: Session, session_id: int):
    return db.query(models.Participant).filter(
        models.Participant.session_id == session_id
    ).all()


# ─── MESSAGES ────────────────────────────────────────────────────────────────

def get_messages(db: Session, session_id: int):
    return db.query(models.Message).filter(
        models.Message.session_id == session_id
    ).order_by(models.Message.sent_at.asc()).all()

def send_message(db: Session, session_id: int, sender_id: int, content: str):
    session = db.query(models.Session).filter(models.Session.id == session_id).first()
    if session and session.sport == "Direct Message":
        # Ensure they are buddies to keep chatting
        # Get the other participant
        other_user_id = session.organizer_id if session.organizer_id != sender_id else None
        if not other_user_id:
            p = db.query(models.Participant).filter(
                models.Participant.session_id == session_id,
                models.Participant.user_id != sender_id
            ).first()
            if p:
                other_user_id = p.user_id
        if other_user_id and not is_buddy(db, sender_id, other_user_id):
            raise ValueError("Not buddies")

    msg = models.Message(session_id=session_id, sender_id=sender_id, content=content)
    db.add(msg)
    db.commit()
    db.refresh(msg)
    
    # Notify other participants
    sender = get_user(db, sender_id)
    participants = get_participants(db, session_id)
    for p in participants:
        if p.user_id != sender_id and p.status == "accepted":
            _create_notification(db, p.user_id, f"New Message from {sender.name}", content[:50], "message", session_id)
            
    # Also notify organizer if not the sender
    if session.organizer_id != sender_id:
         _create_notification(db, session.organizer_id, f"New Message from {sender.name}", content[:50], "message", session_id)
         
    return msg


# ─── RATINGS ─────────────────────────────────────────────────────────────────

def create_rating(db: Session, rating: schemas.RatingCreate, rater_id: int):
    r = models.Rating(**rating.dict(), rater_id=rater_id)
    db.add(r)
    db.commit()
    # update avg rating
    user = get_user(db, rating.rated_user_id)
    all_ratings = db.query(models.Rating).filter(
        models.Rating.rated_user_id == rating.rated_user_id
    ).all()
    user.avg_rating = sum(x.score for x in all_ratings) / len(all_ratings)
    user.total_ratings = len(all_ratings)
    db.commit()
    db.refresh(r)
    return r

def get_ratings(db: Session, user_id: int):
    return db.query(models.Rating).filter(
        models.Rating.rated_user_id == user_id
    ).order_by(models.Rating.created_at.desc()).all()


# ─── NOTIFICATIONS ────────────────────────────────────────────────────────────

def _create_notification(db: Session, user_id: int, title: str, body: str, type: str, ref_id: int):
    n = models.Notification(user_id=user_id, title=title, body=body, type=type, reference_id=ref_id)
    db.add(n)
    db.commit()

def get_notifications(db: Session, user_id: int):
    return db.query(models.Notification).filter(
        models.Notification.user_id == user_id
    ).order_by(models.Notification.created_at.desc()).all()

def mark_notification_read(db: Session, notif_id: int, user_id: int):
    n = db.query(models.Notification).filter(
        models.Notification.id == notif_id,
        models.Notification.user_id == user_id
    ).first()
    if n:
        n.is_read = True
        db.commit()
