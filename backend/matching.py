"""
PlayBuddy ML Matching — Cosine Similarity
Matches players based on: preferred_sports, skill_level, city
"""
import numpy as np
from sklearn.metrics.pairwise import cosine_similarity
from sklearn.preprocessing import MultiLabelBinarizer
from sqlalchemy.orm import Session
import models

SPORTS = ["cricket", "football", "badminton", "volleyball", "basketball", "tennis", "kabaddi", "hockey"]
SKILL_MAP = {"beginner": 0, "intermediate": 1, "advanced": 2}

def _encode_user(user: models.User, all_cities: list) -> np.ndarray:
    # Sport one-hot
    sports = [s.strip().lower() for s in (user.preferred_sports or "").split(",") if s.strip()]
    sport_vec = [1 if s in sports else 0 for s in SPORTS]
    # Skill level
    skill_val = SKILL_MAP.get(user.skill_level or "beginner", 0) / 2.0
    # City one-hot (simplified)
    city_idx = [1 if (user.city or "").lower() == c else 0 for c in all_cities]
    return np.array(sport_vec + [skill_val] + city_idx)

def get_similar_players(db: Session, current_user: models.User, top_k: int = 10):
    # Exclude self and anyone we already have a relationship with
    from sqlalchemy import or_, and_
    
    # Get IDs of users with existing buddy relationships (any status)
    related_ids = db.query(models.BuddyRequest.sender_id).filter(models.BuddyRequest.receiver_id == current_user.id).all()
    related_ids += db.query(models.BuddyRequest.receiver_id).filter(models.BuddyRequest.sender_id == current_user.id).all()
    related_ids = [r[0] for r in related_ids]
    
    all_users = db.query(models.User).filter(
        models.User.id != current_user.id,
        ~models.User.id.in_(related_ids)
    ).all()
    
    if not all_users:
        return []

    all_cities = list(set(
        (u.city or "").lower() for u in [current_user] + all_users if u.city
    ))

    current_vec = _encode_user(current_user, all_cities).reshape(1, -1)
    user_vecs = np.array([_encode_user(u, all_cities) for u in all_users])

    if user_vecs.shape[1] == 0:
        return all_users[:top_k]

    similarities = cosine_similarity(current_vec, user_vecs)[0]
    ranked_indices = np.argsort(similarities)[::-1][:top_k]
    return [all_users[i] for i in ranked_indices]
