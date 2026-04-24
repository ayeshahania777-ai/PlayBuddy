from pydantic import BaseModel, EmailStr
from typing import Optional, List
from datetime import datetime

# ─── USER ────────────────────────────────────────────────────────────────────

class UserCreate(BaseModel):
    name: str
    last_name: Optional[str] = None
    email: EmailStr
    password: str
    phone: Optional[str] = None
    age: Optional[int] = None
    gender: Optional[str] = None
    city: Optional[str] = None
    address_area: Optional[str] = None
    address_street: Optional[str] = None
    address_state: Optional[str] = None
    address_country: Optional[str] = None
    availability: Optional[str] = None
    preferred_sports: Optional[str] = None
    skill_level: Optional[str] = "beginner"

class UserUpdate(BaseModel):
    name: Optional[str] = None
    last_name: Optional[str] = None
    phone: Optional[str] = None
    age: Optional[int] = None
    gender: Optional[str] = None
    city: Optional[str] = None
    address_area: Optional[str] = None
    address_street: Optional[str] = None
    address_state: Optional[str] = None
    address_country: Optional[str] = None
    availability: Optional[str] = None
    bio: Optional[str] = None
    preferred_sports: Optional[str] = None
    skill_level: Optional[str] = None
    avatar_url: Optional[str] = None

class UserOut(BaseModel):
    id: int
    name: str
    last_name: Optional[str]
    email: str
    phone: Optional[str]
    age: Optional[int]
    gender: Optional[str]
    city: Optional[str]
    address_area: Optional[str]
    address_street: Optional[str]
    address_state: Optional[str]
    address_country: Optional[str]
    availability: Optional[str]
    bio: Optional[str]
    preferred_sports: Optional[str]
    skill_level: str
    avatar_url: Optional[str]
    avg_rating: float
    total_ratings: int
    buddy_count: Optional[int] = 0
    successful_meetup_count: Optional[int] = 0
    last_active: Optional[datetime]
    created_at: datetime

    class Config:
        from_attributes = True

class LoginRequest(BaseModel):
    email: EmailStr
    password: str

class TokenResponse(BaseModel):
    token: str
    user: UserOut

# ─── BUDDY REQUEST ────────────────────────────────────────────────────────────

class BuddyRequestOut(BaseModel):
    id: int
    sender_id: int
    receiver_id: int
    sender: UserOut
    receiver: UserOut
    status: str
    created_at: datetime

    class Config:
        from_attributes = True


# ─── SESSION ─────────────────────────────────────────────────────────────────

class SessionCreate(BaseModel):
    title: str
    sport: str
    description: Optional[str] = None
    city: Optional[str] = None
    location: Optional[str] = None
    date_time: datetime
    max_players: Optional[int] = 10
    skill_level: Optional[str] = "beginner"

class SessionOut(BaseModel):
    id: int
    title: str
    sport: str
    description: Optional[str]
    city: Optional[str]
    location: Optional[str]
    date_time: datetime
    max_players: int
    skill_level: str
    organizer_id: int
    organizer: UserOut
    is_active: bool
    is_completed: bool
    participant_count: Optional[int] = 0
    created_at: datetime

    class Config:
        from_attributes = True


# ─── PARTICIPANT ──────────────────────────────────────────────────────────────

class ParticipantOut(BaseModel):
    id: int
    session_id: int
    user_id: int
    user: UserOut
    status: str
    joined_at: datetime

    class Config:
        from_attributes = True

class ParticipantUpdate(BaseModel):
    status: str  # accepted / declined


# ─── MESSAGE ─────────────────────────────────────────────────────────────────

class MessageCreate(BaseModel):
    content: str

class MessageOut(BaseModel):
    id: int
    session_id: int
    sender_id: int
    sender: UserOut
    content: str
    sent_at: datetime

    class Config:
        from_attributes = True


# ─── RATING ──────────────────────────────────────────────────────────────────

class RatingCreate(BaseModel):
    rated_user_id: int
    session_id: Optional[int] = None
    score: int
    comment: Optional[str] = None

class RatingOut(BaseModel):
    id: int
    rater_id: int
    rated_user_id: int
    session_id: Optional[int]
    score: int
    comment: Optional[str]
    created_at: datetime

    class Config:
        from_attributes = True


# ─── NOTIFICATION ─────────────────────────────────────────────────────────────

class NotificationOut(BaseModel):
    id: int
    user_id: int
    title: str
    body: str
    type: Optional[str]
    reference_id: Optional[int]
    is_read: bool
    created_at: datetime

    class Config:
        from_attributes = True
