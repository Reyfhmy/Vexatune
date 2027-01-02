class AppStrings {
  final String code;
  final String name;

  final String navQueue;
  final String navPlaylists;
  final String navExplore;
  final String navSettings;

  final String settingsTitle;
  final String settingsSubtitle;
  final String languageTitle;
  final String languageSubtitle;

  final String exploreTitle;
  final String exploreSubtitle;
  final String allSongs;
  final String favorites;
  final String recentlyAdded;
  final String recentlyPlayed;
  final String mostPlayed;
  final String notPlayed;
  final String listeningRecap;
  final String recapSubtitle;

  const AppStrings({
    required this.code,
    required this.name,
    required this.navQueue,
    required this.navPlaylists,
    required this.navExplore,
    required this.navSettings,
    required this.settingsTitle,
    required this.settingsSubtitle,
    required this.languageTitle,
    required this.languageSubtitle,
    required this.exploreTitle,
    required this.exploreSubtitle,
    required this.allSongs,
    required this.favorites,
    required this.recentlyAdded,
    required this.recentlyPlayed,
    required this.mostPlayed,
    required this.notPlayed,
    required this.listeningRecap,
    required this.recapSubtitle,
  });

  static const AppStrings english = AppStrings(
    code: 'en',
    name: 'English (Default)',
    navQueue: 'Queue',
    navPlaylists: 'Playlists',
    navExplore: 'Explore',
    navSettings: 'Settings',
    settingsTitle: 'Settings',
    settingsSubtitle: 'Customize look, audio behavior, lyrics & library',
    languageTitle: 'Language',
    languageSubtitle: 'App display language (English is default)',
    exploreTitle: 'Explore',
    exploreSubtitle: 'Smart lists & listening history',
    allSongs: 'All songs',
    favorites: 'Favorites',
    recentlyAdded: 'Recently added',
    recentlyPlayed: 'Recently played',
    mostPlayed: 'Most played',
    notPlayed: 'Not played',
    listeningRecap: 'Listening Recap',
    recapSubtitle: 'Shareable Top Songs & Artists cards - PNG or CSV',
  );

  static const AppStrings indonesian = AppStrings(
    code: 'id',
    name: 'Bahasa Indonesia',
    navQueue: 'Antrean',
    navPlaylists: 'Playlist',
    navExplore: 'Jelajahi',
    navSettings: 'Setelan',
    settingsTitle: 'Setelan',
    settingsSubtitle: 'Atur tampilan, audio, lirik & perpustakaan',
    languageTitle: 'Bahasa',
    languageSubtitle: 'Bahasa tampilan aplikasi (default English)',
    exploreTitle: 'Jelajahi',
    exploreSubtitle: 'Daftar pintar & riwayat putar',
    allSongs: 'Semua lagu',
    favorites: 'Favorit',
    recentlyAdded: 'Baru ditambahkan',
    recentlyPlayed: 'Terakhir diputar',
    mostPlayed: 'Paling sering diputar',
    notPlayed: 'Belum diputar',
    listeningRecap: 'Rekap Musik',
    recapSubtitle: 'Kartu Lagu & Artis Teratas - PNG atau CSV',
  );

  static const List<AppStrings> supported = [
    english,
    indonesian,
  ];

  static AppStrings of(String code) {
    for (final s in supported) {
      if (s.code == code) return s;
    }
    return english;
  }
}
