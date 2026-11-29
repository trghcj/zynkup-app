import 'package:zynkup/core/widgets/hover_builder.dart';
import 'package:zynkup/features/clubs/screens/all_clubs_screen.dart';
import 'package:zynkup/features/events/screens/past_events_screen.dart';
import 'package:flutter/material.dart';
import 'package:zynkup/core/api/api_service.dart';
import 'package:zynkup/core/theme/app_theme.dart';
import 'package:zynkup/core/widgets/event_card_widget.dart';
import 'package:zynkup/core/widgets/login_prompt_sheet.dart';
import 'package:zynkup/core/widgets/zynk_background.dart';
import 'package:zynkup/features/clubs/screens/club_profile_screen.dart';
import 'package:zynkup/features/events/models/event_model.dart';
import 'package:zynkup/features/events/screens/event_details_screen.dart';
import 'package:zynkup/features/events/screens/create_event_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zynkup/core/widgets/zynk_skeleton.dart';
import 'package:zynkup/core/widgets/zynk_empty_state.dart';
import 'package:zynkup/core/widgets/scroll_arrows.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  var _events = <Event>[];
  bool _loading = true;
  // True when the events request failed (shown as "couldn't load" + Retry,
  // not as "no upcoming events").
  bool _loadFailed = false;
  int _activeStudents = 0;
  int _eventsThisWeek = 0;
  List<String> _activeAvatars = [];
  List<dynamic> _clubs = [];
  String _filter = 'All Events';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    ApiService.clubDeleted.addListener(_onClubDeleted);
    ApiService.clubCreated.addListener(_onClubCreated);
    ApiService.clubUpdated.addListener(_onClubUpdated);
    ApiService.eventUpdated.addListener(_onEventUpdated);
  }

  void _onClubDeleted() {
    final deletedId = ApiService.clubDeleted.value;
    if (deletedId != null && mounted) {
      setState(() {
        _clubs.removeWhere((c) => c['id'].toString() == deletedId.toString());
      });
    }
  }

  void _onClubCreated() {
    final newClub = ApiService.clubCreated.value;
    if (newClub != null && mounted) {
      setState(() {
        _clubs.removeWhere((c) => c['id'].toString() == newClub['id'].toString());
        _clubs.insert(0, newClub);
      });
    }
  }

  void _onClubUpdated() {
    final updatedClub = ApiService.clubUpdated.value;
    if (updatedClub != null && mounted) {
      setState(() {
        final idx = _clubs.indexWhere((c) => c['id'].toString() == updatedClub['id'].toString());
        if (idx != -1) {
          _clubs[idx] = updatedClub;
        }
      });
    }
  }

  void _onEventUpdated() {
    final updatedData = ApiService.eventUpdated.value;
    if (updatedData != null && mounted) {
      final updatedEvent = Event.fromJson(updatedData);
      setState(() {
        final idx = _events.indexWhere((e) => e.id == updatedEvent.id);
        if (idx != -1) {
          _events[idx] = updatedEvent;
        }
      });
    }
  }
  
  @override
  void dispose() {
    ApiService.clubDeleted.removeListener(_onClubDeleted);
    ApiService.clubCreated.removeListener(_onClubCreated);
    ApiService.clubUpdated.removeListener(_onClubUpdated);
    ApiService.eventUpdated.removeListener(_onEventUpdated);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    var eventsFailed = false;
    final results = await Future.wait([
      ApiService.fetchEvents(force: true, limit: 50).catchError((_) {
        eventsFailed = true;
        return <dynamic>[];
      }),
      ApiService.getCampusStats(),
      ApiService.getClubs(),
    ]);

    if (!mounted) return;

    final eventsData = results[0] as List<dynamic>;
    final statsData = results[1] as Map<String, dynamic>;
    final clubsData = results[2] as List<dynamic>;

    setState(() {
      _events = eventsData.map((item) => Event.fromJson(item as Map<String, dynamic>)).toList();
      _activeStudents = statsData['active_students'] as int? ?? 0;
      _eventsThisWeek = statsData['events_this_week'] as int? ?? 0;
      _activeAvatars = List<String>.from(statsData['active_avatars'] ?? []);
      _clubs = clubsData;
      _loadFailed = eventsFailed;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;
    return SafeArea(
      child: ZynkBackground(
        child: RefreshIndicator(
          color: ZynkColors.primary,
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 12, ZynkLayout.gutter(context), 16),
                      child: TextField(
                        controller: _searchController,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Search events, clubs, or topics...',
                          hintStyle: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                          ),
                          suffixIcon: _searchQuery.isNotEmpty 
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Theme.of(context).colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: ZynkColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                _buildSearchResults(isDesktop)
              else
                _buildDiscoverContent(isDesktop),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(bool isDesktop) {
    final matchedEvents = _events.where((e) => e.title.toLowerCase().contains(_searchQuery) || e.category.name.toLowerCase().contains(_searchQuery)).toList();
    final matchedClubs = _clubs.where((c) => (c['name'] ?? '').toString().toLowerCase().contains(_searchQuery)).toList();
    
    if (matchedEvents.isEmpty && matchedClubs.isEmpty) {
      return SliverToBoxAdapter(
        child: ZEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No results found',
          subtitle: 'Try searching for something else.',
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (matchedClubs.isNotEmpty) ...[
                   Text('Clubs', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: matchedClubs.map((club) {
                      return GestureDetector(
                        onTap: () async {
                          final res = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClubProfileScreen(
                                clubId: club['id'].toString(),
                                clubName: club['name']?.toString() ?? 'Club',
                              ),
                            ),
                          );
                          if (res == true && mounted) _load();
                        },
                        child: Container(
                          width: isDesktop ? 300 : MediaQuery.of(context).size.width - 2 * ZynkLayout.gutter(context),
                          padding: EdgeInsets.all(ZynkLayout.cardPadding(context)),
                          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
                          child: Row(
                            children: [
                              CircleAvatar(radius: 24, backgroundColor: ZynkColors.darkSurface2, backgroundImage: club['logo_url'] != null ? CachedNetworkImageProvider(club['logo_url']) : null, child: club['logo_url'] == null ? const Icon(Icons.groups_rounded, color: ZynkColors.darkMuted) : null),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(club['name'] ?? 'Club', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 4),
                                    Text(club['category'] ?? 'Community', style: TextStyle(color: ZynkColors.primary, fontSize: 12)),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                ],
                if (matchedEvents.isNotEmpty) ...[
                   Text('Events', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
                  const SizedBox(height: 16),
                  isDesktop 
                    ? GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 400, mainAxisSpacing: 20, crossAxisSpacing: 20, mainAxisExtent: 140),
                        itemCount: matchedEvents.length,
                        itemBuilder: (context, index) => EventCardWidget(event: matchedEvents[index], onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(event: matchedEvents[index])))),
                      )
                    : Column(children: matchedEvents.map((e) => Padding(padding: EdgeInsets.only(bottom: ZynkLayout.isCompact(context) ? 12 : 16), child: EventCardWidget(event: e, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(event: e)))))).toList()),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoverContent(bool isDesktop) {
    if (_loading) {
      return SliverToBoxAdapter(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
              child: Column(
                children: List.generate(4, (index) => const Padding(padding: EdgeInsets.only(bottom: 20), child: ZSkeleton(width: double.infinity, height: 140, borderRadius: 16))),
              ),
            ),
          ),
        ),
      );
    }
    
    final filteredEvents = _events.where((event) {
      if (_filter == 'All Events') return true;
      return event.category.name.toLowerCase() == _filter.toLowerCase();
    }).toList();

    final upcoming = filteredEvents.where((event) => event.date.isAfter(DateTime.now())).toList();
    final past = filteredEvents.where((event) => event.date.isBefore(DateTime.now())).toList();
    past.sort((a, b) => b.date.compareTo(a.date));

    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(activeStudents: _activeStudents, eventsThisWeek: _eventsThisWeek, activeAvatars: _activeAvatars),
              Padding(
                padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 0, ZynkLayout.gutter(context), 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filter,
                          isDense: true, // compact pill instead of a 48px-tall control
                          borderRadius: BorderRadius.circular(12),
                          dropdownColor: Theme.of(context).colorScheme.surface,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: ZynkColors.primary, size: 18),
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 13, fontWeight: FontWeight.w600),
                          items: ['All Events', 'tech', 'cultural', 'sports', 'workshop', 'seminar'].map((String value) => DropdownMenuItem<String>(value: value, child: Text(value, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 13, fontWeight: FontWeight.w600)))).toList(),
                          onChanged: (newValue) {
                            if (newValue != null) setState(() => _filter = newValue);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Upcoming / Trending Title
               Padding(
                padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 16, ZynkLayout.gutter(context), 16),
                child: Text(
                  'Upcoming Events',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (upcoming.isEmpty && _loadFailed)
                ZEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: "Couldn't load events",
                  subtitle: 'Check your connection and try again. If the app was idle, the server can take up to a minute to wake up.',
                  actionLabel: 'Retry',
                  onAction: () {
                    setState(() => _loading = true);
                    _load();
                  },
                )
              else if (upcoming.isEmpty)
                ZEmptyState(
                  icon: Icons.event_busy_rounded, 
                  title: 'No upcoming events', 
                  subtitle: 'There are no events scheduled right now.', 
                  actionLabel: 'Host an Event', 
                  onAction: () {
                    if (!ApiService.hasToken) {
                      showLoginPrompt(context, message: 'Sign in to host events.');
                      return;
                    }
                    Navigator.of(context, rootNavigator: true)
                        .push(MaterialPageRoute(builder: (_) => const CreateEventScreen()))
                        .then((_) => _load());
                  }
                )
              else
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
                  child: isDesktop 
                    ? GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 400, mainAxisSpacing: 20, crossAxisSpacing: 20, mainAxisExtent: 140),
                        itemCount: upcoming.length,
                        itemBuilder: (context, index) => EventCardWidget(event: upcoming[index], onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(event: upcoming[index])))),
                      )
                    : Column(children: upcoming.map((e) => Padding(padding: EdgeInsets.only(bottom: ZynkLayout.isCompact(context) ? 12 : 16), child: EventCardWidget(event: e, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(event: e)))))).toList()),
                ),
              
              const SizedBox(height: 28),
              _ClubsSection(clubs: _clubs, onRefresh: _load),

              if (past.isNotEmpty) ...[
                const SizedBox(height: 12),
                _PastEventsSection(
                  pastEvents: past,
                  allEvents: _events,
                  isDesktop: isDesktop,
                ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int activeStudents;
  final int eventsThisWeek;
  final List<String> activeAvatars;

  const _Header({
    required this.activeStudents,
    required this.eventsThisWeek,
    required this.activeAvatars,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 22, ZynkLayout.gutter(context), 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Text(
            'What is happening\naround you?',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
           Text(
            'Create, register, scan QR passes, and relive campus moments.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
              height: 1.5,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          // Live Activity Ticker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(ZynkRadius.lg),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: ZynkColors.warmAccent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.local_fire_department_rounded, color: ZynkColors.warmAccent, size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$activeStudents+ students active now',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '$eventsThisWeek events happening this week',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                // Avatar Stack
                SizedBox(
                  width: 54,
                  height: 28,
                  child: Stack(
                    children: [
                      for (int i = 0; i < activeAvatars.length && i < 3; i++)
                        Positioned(
                          right: i * 14.0,
                          child: _AvatarBubble(activeAvatars[i]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarBubble extends StatelessWidget {
  final String url;
  const _AvatarBubble(this.url);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.surface, width: 2),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: ClipOval(
        child: CachedNetworkImage(imageUrl: url,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => const Icon(Icons.person, size: 16, color: ZynkColors.darkMuted),
        ),
      ),
    );
  }
}

// ignore: unused_element
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.events});

  final String title;
  final List<Event> events;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 12, ZynkLayout.gutter(context), 14),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [ZynkColors.gold, ZynkColors.orange],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          if (events.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 10, ZynkLayout.gutter(context), 20),
              child: Text(
                'No events found.',
                style: TextStyle(
                  color: ZynkColors.darkMuted.withValues(alpha: 0.6),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 800;
                
                if (isDesktop) {
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: events.map((event) {
                        return SizedBox(
                          width: 320,
                          child: EventCardWidget(
                            event: event,
                            onTap: () => showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => EventDetailsScreen(event: event),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }

                return SizedBox(
                  height: 310,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
                    itemCount: events.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, index) => TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 350 + (index * 80)),
                      tween: Tween(begin: 0.0, end: 1.0),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Transform.translate(
                          offset: Offset(0, 16 * (1.0 - value)),
                          child: Opacity(
                            opacity: value,
                            child: child,
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 270,
                        child: EventCardWidget(
                          event: events[index],
                          onTap: () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => EventDetailsScreen(event: events[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ClubsSection extends StatelessWidget {
  final List<dynamic> clubs;
  final VoidCallback onRefresh;
  const _ClubsSection({required this.clubs, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final accentGreen = isLight ? const Color(0xFF65A30D) : ZynkColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 8, ZynkLayout.gutter(context), 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.groups_rounded, color: accentGreen, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Campus Communities',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AllClubsScreen()),
                  );
                  onRefresh();
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Explore',
                        style: TextStyle(
                          color: accentGreen,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 14, color: accentGreen),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (clubs.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
            child: Container(
              height: 90,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(ZynkRadius.lg),
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              child: Center(
                child: Text(
                  'No clubs founded yet.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55), fontSize: 13),
                ),
              ),
            ),
          )
        else
          ScrollArrows(
            height: 155,
            builder: (context, controller) => ListView.builder(
              controller: controller,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context) - 4),
              itemCount: clubs.length,
              itemBuilder: (context, index) {
                final club = clubs[index] as Map<String, dynamic>;
                final String clubName = club['name'] ?? '';
                final String clubId = (club['id'] ?? '').toString();
                final String? logoUrl = club['logo_url'];
                final displayImage = (logoUrl != null && logoUrl.isNotEmpty)
                    ? logoUrl
                    : 'https://picsum.photos/seed/$clubId/200/200';

                return TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 300 + (index * 60)),
                  tween: Tween(begin: 0.0, end: 1.0),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Transform.translate(
                      offset: Offset(16 * (1.0 - value), 0),
                      child: Opacity(
                        opacity: value,
                        child: child,
                      ),
                    );
                  },
                  child: GestureDetector(
                    onTap: () async {
                      final res = await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ClubProfileScreen(
                          clubId: clubId,
                          clubName: clubName,
                          clubData: club,
                        ),
                      );
                      if (res == true) onRefresh();
                    },
                    child: HoverBuilder(builder: (context, hovering) => Container(
                      // Wider on big screens so club names aren't cut off.
                      width: ZynkLayout.isCompact(context) ? 140 : 200,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(ZynkRadius.lg),
                        border: Border.all(color: hovering ? ZynkColors.primary.withValues(alpha: 0.6) : Theme.of(context).colorScheme.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(ZynkRadius.sm),
                            child: CachedNetworkImage(
                              imageUrl: displayImage,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            clubName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            clubSubtitle(club),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PastEventsSection extends StatelessWidget {
  final List<Event> pastEvents;
  final List<Event> allEvents;
  final bool isDesktop;

  const _PastEventsSection({
    required this.pastEvents,
    required this.allEvents,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    if (pastEvents.isEmpty) return const SizedBox.shrink();
    final isLight = Theme.of(context).brightness == Brightness.light;
    final accentGreen = isLight ? const Color(0xFF65A30D) : ZynkColors.primary;
    final displayedEvents = pastEvents.take(10).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(ZynkLayout.gutter(context), 16, ZynkLayout.gutter(context), 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.history_rounded, color: accentGreen, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Previous Events',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PastEventsScreen(initialEvents: allEvents),
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All (${pastEvents.length})',
                      style: TextStyle(
                        color: accentGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: accentGreen),
                  ],
                ),
              ),
            ],
          ),
        ),
        ScrollArrows(
          height: 180,
          builder: (context, controller) => ListView.separated(
            controller: controller,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: ZynkLayout.gutter(context)),
            itemCount: displayedEvents.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final event = displayedEvents[index];
              return _PastEventMiniCard(
                event: event,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EventDetailsScreen(event: event)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PastEventMiniCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;

  const _PastEventMiniCard({
    required this.event,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = event.imageUrls.isNotEmpty;
    final imageUrl = hasImage ? event.imageUrls.first : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 230,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Image / Header Banner
            SizedBox(
              height: 95,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null)
                    CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _fallbackCover(context),
                    )
                  else
                    _fallbackCover(context),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.4),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        event.category.name.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_outline_rounded, color: Color(0xFFD9F99D), size: 10),
                          SizedBox(width: 3),
                          Text(
                            'Concluded',
                            style: TextStyle(color: Color(0xFFD9F99D), fontSize: 9, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Bottom Info
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          event.venue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackCover(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF334155), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.event_available_rounded, size: 28, color: Colors.white24),
      ),
    );
  }
}
