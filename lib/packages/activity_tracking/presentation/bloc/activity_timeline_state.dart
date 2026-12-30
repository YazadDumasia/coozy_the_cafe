part of 'activity_timeline_cubit.dart';

sealed class ActivityTimelineState extends Equatable {
  const ActivityTimelineState();

  @override
  List<Object?> get props => [];
}

class ActivityTimelineInitial extends ActivityTimelineState {
  const ActivityTimelineInitial();
}

class ActivityTimelineLoading extends ActivityTimelineState {
  const ActivityTimelineLoading();
}

class ActivityTimelineUnauthorized extends ActivityTimelineState {
  const ActivityTimelineUnauthorized({
    this.isOwnerTierLockedForManager = false,
  });

  final bool isOwnerTierLockedForManager;

  @override
  List<Object?> get props => [isOwnerTierLockedForManager];
}

class ActivityTimelineError extends ActivityTimelineState {
  const ActivityTimelineError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class ActivityTimelineLoaded extends ActivityTimelineState {
  const ActivityTimelineLoaded({
    required this.actorContext,
    required this.users,
    required this.logs,
    required this.kpiSummary,
    required this.filter,
    required this.hasMore,
    this.selectedPerson,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isMutatingDelete = false,
    this.isEmbedded = false,
    this.feedbackMessage,
    this.feedbackIsError = false,
  });

  final ActivityActorContext actorContext;
  final List<ActivityUserProfileSummary> users;
  final ActivityUserProfileSummary? selectedPerson;
  final List<UserActivityLogEntity> logs;
  final ActivityKpiSummary kpiSummary;
  final ActivityFilter filter;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isRefreshing;
  final bool isMutatingDelete;
  final bool isEmbedded;
  final String? feedbackMessage;
  final bool feedbackIsError;

  ActivityTimelineLoaded copyWith({
    ActivityActorContext? actorContext,
    List<ActivityUserProfileSummary>? users,
    ActivityUserProfileSummary? selectedPerson,
    bool clearSelectedPerson = false,
    List<UserActivityLogEntity>? logs,
    ActivityKpiSummary? kpiSummary,
    ActivityFilter? filter,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isMutatingDelete,
    bool? isEmbedded,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? feedbackIsError,
  }) {
    return ActivityTimelineLoaded(
      actorContext: actorContext ?? this.actorContext,
      users: users ?? this.users,
      selectedPerson: clearSelectedPerson
          ? null
          : (selectedPerson ?? this.selectedPerson),
      logs: logs ?? this.logs,
      kpiSummary: kpiSummary ?? this.kpiSummary,
      filter: filter ?? this.filter,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isMutatingDelete: isMutatingDelete ?? this.isMutatingDelete,
      isEmbedded: isEmbedded ?? this.isEmbedded,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      feedbackIsError: clearFeedback
          ? false
          : (feedbackIsError ?? this.feedbackIsError),
    );
  }

  @override
  List<Object?> get props => [
    actorContext,
    users,
    selectedPerson,
    logs,
    kpiSummary,
    filter,
    hasMore,
    isLoadingMore,
    isRefreshing,
    isMutatingDelete,
    isEmbedded,
    feedbackMessage,
    feedbackIsError,
  ];
}
