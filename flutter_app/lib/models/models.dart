// lib/models/models.dart

class UserModel {
  final int id;
  final String name;
  final String? lastName;
  final String email;
  final String? phone;
  final int? age;
  final String? gender;
  final String? city;
  final String? addressArea;
  final String? addressStreet;
  final String? addressState;
  final String? addressCountry;
  final String? availability;
  final String? bio;
  final String? preferredSports;
  final String skillLevel;
  final String? avatarUrl;
  final double avgRating;
  final int totalRatings;
  final int buddyCount;
  final int successfulMeetupCount;
  final int successfulMeetingsCount;
  final String? lastActive;
  final String createdAt;

  UserModel({
    required this.id,
    required this.name,
    this.lastName,
    required this.email,
    this.phone,
    this.age,
    this.gender,
    this.city,
    this.addressArea,
    this.addressStreet,
    this.addressState,
    this.addressCountry,
    this.availability,
    this.bio,
    this.preferredSports,
    required this.skillLevel,
    this.avatarUrl,
    required this.avgRating,
    required this.totalRatings,
    this.buddyCount = 0,
    this.successfulMeetupCount = 0,
    this.successfulMeetingsCount = 0,
    this.lastActive,
    required this.createdAt,
  });

  List<String> get sports =>
      (preferredSports ?? '').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  factory UserModel.fromJson(Map<String, dynamic> j) {
    final meetupCount = j['successful_meetup_count'] ?? j['successful_meetings_count'] ?? 0;
    return UserModel(
        id: j['id'],
        name: j['name'],
        lastName: j['last_name'],
        email: j['email'],
        phone: j['phone'],
        age: j['age'],
        gender: j['gender'],
        city: j['city'],
        addressArea: j['address_area'],
        addressStreet: j['address_street'],
        addressState: j['address_state'],
        addressCountry: j['address_country'],
        availability: j['availability'],
        bio: j['bio'],
        preferredSports: j['preferred_sports'],
        skillLevel: j['skill_level'] ?? 'beginner',
        avatarUrl: j['avatar_url'],
        avgRating: (j['avg_rating'] ?? 0.0).toDouble(),
        totalRatings: j['total_ratings'] ?? 0,
        buddyCount: j['buddy_count'] ?? 0,
        successfulMeetupCount: meetupCount,
        successfulMeetingsCount: meetupCount,
        lastActive: j['last_active'],
        createdAt: j['created_at'] ?? '',
      );
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'email': email, 'phone': phone,
        'city': city, 'bio': bio, 'preferred_sports': preferredSports,
        'skill_level': skillLevel, 'avatar_url': avatarUrl,
        'avg_rating': avgRating, 'total_ratings': totalRatings,
        'successful_meetup_count': successfulMeetupCount,
        'successful_meetings_count': successfulMeetingsCount,
        'created_at': createdAt,
      };
}

class SessionModel {
  final int id;
  final String title;
  final String sport;
  final String? description;
  final String? city;
  final String? location;
  final String dateTime;
  final int maxPlayers;
  final String skillLevel;
  final int organizerId;
  final UserModel organizer;
  final bool isActive;
  final bool isCompleted;
  final int participantCount;
  final String createdAt;

  SessionModel({
    required this.id,
    required this.title,
    required this.sport,
    this.description,
    this.city,
    this.location,
    required this.dateTime,
    required this.maxPlayers,
    required this.skillLevel,
    required this.organizerId,
    required this.organizer,
    required this.isActive,
    required this.isCompleted,
    required this.participantCount,
    required this.createdAt,
  });

  factory SessionModel.fromJson(Map<String, dynamic> j) => SessionModel(
        id: j['id'],
        title: j['title'],
        sport: j['sport'],
        description: j['description'],
        city: j['city'],
        location: j['location'],
        dateTime: j['date_time'],
        maxPlayers: j['max_players'] ?? 10,
        skillLevel: j['skill_level'] ?? 'beginner',
        organizerId: j['organizer_id'],
        organizer: UserModel.fromJson(j['organizer']),
        isActive: j['is_active'] ?? true,
        isCompleted: j['is_completed'] ?? false,
        participantCount: j['participant_count'] ?? 0,
        createdAt: j['created_at'] ?? '',
      );
}

class ParticipantModel {
  final int id;
  final int sessionId;
  final int userId;
  final UserModel user;
  final String status;
  final String joinedAt;

  ParticipantModel({
    required this.id,
    required this.sessionId,
    required this.userId,
    required this.user,
    required this.status,
    required this.joinedAt,
  });

  factory ParticipantModel.fromJson(Map<String, dynamic> j) => ParticipantModel(
        id: j['id'],
        sessionId: j['session_id'],
        userId: j['user_id'],
        user: UserModel.fromJson(j['user']),
        status: j['status'],
        joinedAt: j['joined_at'] ?? '',
      );
}

class MessageModel {
  final int id;
  final int sessionId;
  final int senderId;
  final UserModel sender;
  final String content;
  final String sentAt;

  MessageModel({
    required this.id,
    required this.sessionId,
    required this.senderId,
    required this.sender,
    required this.content,
    required this.sentAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> j) => MessageModel(
        id: j['id'],
        sessionId: j['session_id'],
        senderId: j['sender_id'],
        sender: UserModel.fromJson(j['sender']),
        content: j['content'],
        sentAt: j['sent_at'] ?? '',
      );
}

class NotificationModel {
  final int id;
  final int userId;
  final String title;
  final String body;
  final String? type;
  final int? referenceId;
  final bool isRead;
  final String createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.type,
    this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) => NotificationModel(
        id: j['id'],
        userId: j['user_id'],
        title: j['title'],
        body: j['body'],
        type: j['type'],
        referenceId: j['reference_id'],
        isRead: j['is_read'] ?? false,
        createdAt: j['created_at'] ?? '',
      );
}

class RatingModel {
  final int id;
  final int raterId;
  final int ratedUserId;
  final int? sessionId;
  final int score;
  final String? comment;
  final String createdAt;

  RatingModel({
    required this.id,
    required this.raterId,
    required this.ratedUserId,
    this.sessionId,
    required this.score,
    this.comment,
    required this.createdAt,
  });

  factory RatingModel.fromJson(Map<String, dynamic> j) => RatingModel(
        id: j['id'],
        raterId: j['rater_id'],
        ratedUserId: j['rated_user_id'],
        sessionId: j['session_id'],
        score: j['score'],
        comment: j['comment'],
        createdAt: j['created_at'] ?? '',
      );
}
