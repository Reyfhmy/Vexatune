class AppStrings {
  final String code;
  final String name;
  final Map<String, String> _translations;

  const AppStrings({
    required this.code,
    required this.name,
    required Map<String, String> translations,
  }) : _translations = translations;

  static const Map<String, String> _en = {
    // Bottom nav & core headers
    'navQueue': 'Queue',
    'navPlaylists': 'Playlists',
    'navExplore': 'Explore',
    'navSettings': 'Settings',
    'settingsTitle': 'Settings',
    'settingsSubtitle': 'Customize look, audio behavior, lyrics & library',
    'languageTitle': 'Language',
    'languageSubtitle': 'App display language (English is default)',
    'exploreTitle': 'Explore',
    'exploreSubtitle': 'Smart lists & listening history',

    // Smart lists
    'allSongs': 'All songs',
    'favorites': 'Favorites',
    'recentlyAdded': 'Recently added',
    'recentlyPlayed': 'Recently played',
    'mostPlayed': 'Most played',
    'notPlayed': 'Not played',
    'listeningRecap': 'Listening Recap',
    'recapSubtitle': 'Shareable Top Songs & Artists cards - PNG or CSV',
    'recap': 'Recap',
    'filterByDaysHint': 'Filter by days',
    'weekMonthAllTimeHint': 'Week, month & all time',
    'shuffleAll': 'Shuffle all',
    'noMatchingSongs': 'No matching songs yet.',

    // Periods & months
    'allTime': 'All time',
    'thisYear': 'This year',
    'past12Months': '12 months',
    'pastWeek': 'Past week',
    'thisWeek': 'This week',
    'past1Day': 'Past 1 day',
    'pastNDays': 'Past {n} days',
    'month1': 'January',
    'month2': 'February',
    'month3': 'March',
    'month4': 'April',
    'month5': 'May',
    'month6': 'June',
    'month7': 'July',
    'month8': 'August',
    'month9': 'September',
    'month10': 'October',
    'month11': 'November',
    'month12': 'December',

    // Counts
    'tracksLabel': 'tracks',
    'songSingular': 'song',
    'songPlural': 'songs',

    // Queue & Playlists
    'queueEmptyTitle': 'Your queue is empty',
    'queueEmptySubtitle':
        'Add songs from Explore or Playlists, or create a new queue.',
    'queuesTitle': 'Queues',
    'queuesAndPlaylists': 'Queues & Playlists',
    'multipleQueues': 'MULTIPLE QUEUES',
    'smartCollections': 'SMART COLLECTIONS',
    'customPlaylists': 'CUSTOM PLAYLISTS',
    'emptyPlaylistsHint':
        'Tap + above to create your first custom playlist.',
    'newQueue': 'New Queue',
    'newIndependentQueue': 'New Independent Queue',
    'queueNameHint': 'e.g., Gym Mix, Drive',
    'newPlaylist': 'New Playlist',
    'playlistNameHint': 'Playlist name',
    'renamePlaylist': 'Rename Playlist',
    'renameQueue': 'Rename queue',
    'clearQueue': 'Clear queue',
    'deleteQueue': 'Delete queue',
    'browseSongs': 'Browse songs',
    'searchInQueue': 'Search in this queue...',
    'searchInList': 'Search in this list...',
    'noTracksYet': 'No tracks here yet.',
    'playAll': 'Play All',

    // Actions & dialogs
    'songInfo': 'Song info',
    'playNext': 'Play after current song',
    'addToCurrentQueue': 'Add to currently playing queue',
    'addToAQueue': 'Add to a queue',
    'addToPlaylists': 'Add to playlists',
    'removeFromPlaylists': 'Remove from playlists',
    'editTags': 'Edit tags',
    'share': 'Share',
    'hideFromLibrary': 'Hide from library',
    'cancel': 'Cancel',
    'save': 'Save',
    'add': 'Add',
    'remove': 'Remove',
    'done': 'Done',
    'create': 'Create',
    'rename': 'Rename',
    'delete': 'Delete',
    'shuffle': 'Shuffle',

    // Settings section headers
    'secAppearanceTitle': 'Appearance & Theme',
    'secAppearanceSub': 'Background style, adaptive tint & colors',
    'secAudioTitle': 'Playback & Audio',
    'secAudioSub': 'Transitions, controls, Bluetooth & resume',
    'secLyricsTitle': 'Lyrics & Sync',
    'secLyricsSub': 'Local .lrc / .txt detection & screen awake',
    'secLibraryTitle': 'Library & Storage',
    'secLibrarySub': 'Scanning rules, sorting, hidden songs & RAM savers',
    'secInterfaceTitle': 'Interface & Notifications',
    'secInterfaceSub': 'Visualizer, media controls & swipe gestures',
    'secBackupTitle': 'Backup & About',
    'secBackupSub': 'Export playlists, stats & app version',

    // Interface & Notifications body
    'visualizerTitle': 'Real-time waveform visualizer',
    'visualizerSub':
        'Show animated audio bars reacting to your music on Now Playing',
    'grantLiveBeatSync': 'Grant Live Beat Sync Permission',
    'notifSeekTitle': 'Notification: -{s}s / +{s}s buttons',
    'notifSeekSub': 'Add quick rewind & fast-forward buttons to the media shade',
    'notifCloseTitle': 'Notification: close (X) button',
    'notifCloseSub':
        'Show an X button to stop playback and dismiss the notification',
    'swipeGesturesTitle': 'Swipe gestures on Now Playing',
    'swipeGesturesSub':
        'Swipe horizontally on artwork area to skip tracks quickly',

    // Backup & About body
    'exportJson': 'Export JSON',
    'importJson': 'Import JSON',
    'exportPlayStatsCsv': 'Export Play Stats (CSV)',
    'autoDailyBackupTitle': 'Automatic daily local backup',
    'autoDailyBackupSub':
        'Saves playlists, EQ & settings on your device once a day',
    'lastSaved': 'Last saved:',
    'restoreLatestBackup': 'Restore Latest Auto-Backup',
    'whatsNewChangelog': "What's New & Changelog",
  };

  static const AppStrings english = AppStrings(
    code: 'en',
    name: 'English',
    translations: _en,
  );

  static const AppStrings indonesian = AppStrings(
    code: 'id',
    name: 'Bahasa Indonesia',
    translations: {
      // Bottom nav & core headers
      'navQueue': 'Antrean',
      'navPlaylists': 'Playlist',
      'navExplore': 'Jelajahi',
      'navSettings': 'Setelan',
      'settingsTitle': 'Setelan',
      'settingsSubtitle': 'Atur tampilan, audio, lirik & perpustakaan',
      'languageTitle': 'Bahasa',
      'languageSubtitle': 'Bahasa tampilan aplikasi (default English)',
      'exploreTitle': 'Jelajahi',
      'exploreSubtitle': 'Daftar pintar & riwayat putar',

      // Smart lists
      'allSongs': 'Semua lagu',
      'favorites': 'Favorit',
      'recentlyAdded': 'Baru ditambahkan',
      'recentlyPlayed': 'Terakhir diputar',
      'mostPlayed': 'Paling sering diputar',
      'notPlayed': 'Belum diputar',
      'listeningRecap': 'Rekap Musik',
      'recapSubtitle': 'Kartu Lagu & Artis Teratas - PNG atau CSV',
      'recap': 'Rekap',
      'filterByDaysHint': 'Filter berdasarkan hari',
      'weekMonthAllTimeHint': 'Minggu, bulan & sepanjang waktu',
      'shuffleAll': 'Acak semua',
      'noMatchingSongs': 'Belum ada lagu yang cocok.',

      // Periods & months
      'allTime': 'Sepanjang waktu',
      'thisYear': 'Tahun ini',
      'past12Months': '12 bulan',
      'pastWeek': 'Minggu lalu',
      'thisWeek': 'Minggu ini',
      'past1Day': '1 hari terakhir',
      'pastNDays': '{n} hari terakhir',
      'month1': 'Januari',
      'month2': 'Februari',
      'month3': 'Maret',
      'month4': 'April',
      'month5': 'Mei',
      'month6': 'Juni',
      'month7': 'Juli',
      'month8': 'Agustus',
      'month9': 'September',
      'month10': 'Oktober',
      'month11': 'November',
      'month12': 'Desember',

      // Counts
      'tracksLabel': 'lagu',
      'songSingular': 'lagu',
      'songPlural': 'lagu',

      // Queue & Playlists
      'queueEmptyTitle': 'Antrean masih kosong',
      'queueEmptySubtitle':
          'Tambahkan lagu dari Jelajahi atau Playlist, atau buat antrean baru.',
      'queuesTitle': 'Antrean',
      'queuesAndPlaylists': 'Antrean & Playlist',
      'multipleQueues': 'BANYAK ANTREAN',
      'smartCollections': 'KOLEKSI PINTAR',
      'customPlaylists': 'PLAYLIST KUSTOM',
      'emptyPlaylistsHint':
          'Ketuk + di atas untuk membuat playlist kustom pertama Anda.',
      'newQueue': 'Antrean Baru',
      'newIndependentQueue': 'Antrean Mandiri Baru',
      'queueNameHint': 'mis. Gym Mix, Berkendara',
      'newPlaylist': 'Playlist Baru',
      'playlistNameHint': 'Nama playlist',
      'renamePlaylist': 'Ubah Nama Playlist',
      'renameQueue': 'Ubah nama antrean',
      'clearQueue': 'Kosongkan antrean',
      'deleteQueue': 'Hapus antrean',
      'browseSongs': 'Lihat lagu',
      'searchInQueue': 'Cari di antrean ini...',
      'searchInList': 'Cari di daftar ini...',
      'noTracksYet': 'Belum ada lagu di sini.',
      'playAll': 'Putar Semua',

      // Actions & dialogs
      'songInfo': 'Info lagu',
      'playNext': 'Putar setelah lagu ini',
      'addToCurrentQueue': 'Tambah ke antrean yang diputar',
      'addToAQueue': 'Tambah ke antrean',
      'addToPlaylists': 'Tambah ke playlist',
      'removeFromPlaylists': 'Hapus dari playlist',
      'editTags': 'Edit tag',
      'share': 'Bagikan',
      'hideFromLibrary': 'Sembunyikan dari daftar',
      'cancel': 'Batal',
      'save': 'Simpan',
      'add': 'Tambah',
      'remove': 'Hapus',
      'done': 'Selesai',
      'create': 'Buat',
      'rename': 'Ubah nama',
      'delete': 'Hapus',
      'shuffle': 'Acak',

      // Settings section headers
      'secAppearanceTitle': 'Tampilan & Tema',
      'secAppearanceSub': 'Gaya latar, warna adaptif & aksen',
      'secAudioTitle': 'Pemutaran & Audio',
      'secAudioSub': 'Transisi, kontrol, Bluetooth & lanjut putar',
      'secLyricsTitle': 'Lirik & Sinkronisasi',
      'secLyricsSub': 'Deteksi file .lrc / .txt lokal & layar tetap menyala',
      'secLibraryTitle': 'Perpustakaan & Penyimpanan',
      'secLibrarySub': 'Aturan pindai, urutan, lagu tersembunyi & hemat RAM',
      'secInterfaceTitle': 'Antarmuka & Notifikasi',
      'secInterfaceSub': 'Visualizer, kontrol media & gestur geser',
      'secBackupTitle': 'Cadangan & Tentang',
      'secBackupSub': 'Ekspor playlist, statistik & versi aplikasi',

      // Interface & Notifications body
      'visualizerTitle': 'Visualizer gelombang real-time',
      'visualizerSub':
          'Tampilkan animasi bar audio mengikuti musik di layar Putar',
      'grantLiveBeatSync': 'Izinkan Sinkronisasi Beat Langsung',
      'notifSeekTitle': 'Notifikasi: tombol -{s}d / +{s}d',
      'notifSeekSub':
          'Tambah tombol mundur & maju cepat pada notifikasi media',
      'notifCloseTitle': 'Notifikasi: tombol tutup (X)',
      'notifCloseSub':
          'Tampilkan tombol X untuk menghentikan musik dan menutup notifikasi',
      'swipeGesturesTitle': 'Gestur geser di layar Putar',
      'swipeGesturesSub':
          'Geser mendatar di area sampul album untuk ganti lagu cepat',

      // Backup & About body
      'exportJson': 'Ekspor JSON',
      'importJson': 'Impor JSON',
      'exportPlayStatsCsv': 'Ekspor Statistik Putar (CSV)',
      'autoDailyBackupTitle': 'Cadangan lokal otomatis harian',
      'autoDailyBackupSub':
          'Simpan playlist, EQ & setelan di perangkat setiap hari',
      'lastSaved': 'Terakhir disimpan:',
      'restoreLatestBackup': 'Pulihkan Cadangan Otomatis Terbaru',
      'whatsNewChangelog': 'Yang Baru & Catatan Perubahan',
    },
  );

  static const AppStrings spanish = AppStrings(
    code: 'es',
    name: 'Español',
    translations: {
      'navQueue': 'Cola',
      'navPlaylists': 'Listas',
      'navExplore': 'Explorar',
      'navSettings': 'Ajustes',
      'settingsTitle': 'Ajustes',
      'settingsSubtitle': 'Personaliza apariencia, audio, letras y biblioteca',
      'languageTitle': 'Idioma',
      'languageSubtitle': 'Idioma de la aplicación (inglés por defecto)',
      'exploreTitle': 'Explorar',
      'exploreSubtitle': 'Listas inteligentes e historial',
      'allSongs': 'Todas las canciones',
      'favorites': 'Favoritas',
      'recentlyAdded': 'Añadidas recientemente',
      'recentlyPlayed': 'Reproducidas recientemente',
      'mostPlayed': 'Más reproducidas',
      'notPlayed': 'No reproducidas',
      'listeningRecap': 'Resumen musical',
      'recap': 'Resumen',
      'allTime': 'Todo el tiempo',
      'thisYear': 'Este año',
      'thisWeek': 'Esta semana',
      'pastWeek': 'Semana pasada',
      'queueEmptyTitle': 'Tu cola está vacía',
      'queuesTitle': 'Colas',
      'queuesAndPlaylists': 'Colas y Listas',
      'newQueue': 'Nueva cola',
      'renameQueue': 'Renombrar cola',
      'clearQueue': 'Vaciar cola',
      'deleteQueue': 'Eliminar cola',
      'browseSongs': 'Ver canciones',
      'searchInQueue': 'Buscar en esta cola...',
      'searchInList': 'Buscar en esta lista...',
      'songInfo': 'Información de la canción',
      'playNext': 'Reproducir después',
      'addToCurrentQueue': 'Añadir a la cola actual',
      'addToAQueue': 'Añadir a una cola',
      'addToPlaylists': 'Añadir a listas',
      'editTags': 'Editar etiquetas',
      'share': 'Compartir',
      'cancel': 'Cancelar',
      'save': 'Guardar',
      'add': 'Añadir',
      'remove': 'Quitar',
      'done': 'Hecho',
      'create': 'Crear',
      'rename': 'Renombrar',
      'delete': 'Eliminar',
      'shuffle': 'Aleatorio',
      'playAll': 'Reproducir todo',
    },
  );

  static const AppStrings french = AppStrings(
    code: 'fr',
    name: 'Français',
    translations: {
      'navQueue': 'File',
      'navPlaylists': 'Playlists',
      'navExplore': 'Explorer',
      'navSettings': 'Paramètres',
      'settingsTitle': 'Paramètres',
      'languageTitle': 'Langue',
      'exploreTitle': 'Explorer',
      'allSongs': 'Tous les titres',
      'favorites': 'Favoris',
      'recentlyAdded': 'Ajoutés récemment',
      'recentlyPlayed': 'Écoutés récemment',
      'mostPlayed': 'Plus écoutés',
      'notPlayed': 'Jamais écoutés',
      'listeningRecap': 'Récap musical',
      'recap': 'Récap',
      'allTime': 'Tout le temps',
      'thisWeek': 'Cette semaine',
      'queueEmptyTitle': 'Votre file est vide',
      'queuesTitle': 'Files',
      'queuesAndPlaylists': 'Files & Playlists',
      'newQueue': 'Nouvelle file',
      'renameQueue': 'Renommer la file',
      'clearQueue': 'Vider la file',
      'deleteQueue': 'Supprimer la file',
      'browseSongs': 'Parcourir',
      'searchInQueue': 'Rechercher dans la file...',
      'searchInList': 'Rechercher dans la liste...',
      'songInfo': 'Infos du titre',
      'playNext': 'Lire ensuite',
      'addToCurrentQueue': 'Ajouter à la file actuelle',
      'addToAQueue': 'Ajouter à une file',
      'addToPlaylists': 'Ajouter aux playlists',
      'editTags': 'Modifier les tags',
      'share': 'Partager',
      'cancel': 'Annuler',
      'save': 'Enregistrer',
      'add': 'Ajouter',
      'done': 'Terminé',
      'create': 'Créer',
      'rename': 'Renommer',
      'delete': 'Supprimer',
      'playAll': 'Tout lire',
    },
  );

  static const AppStrings german = AppStrings(
    code: 'de',
    name: 'Deutsch',
    translations: {
      'navQueue': 'Warteschlange',
      'navPlaylists': 'Playlists',
      'navExplore': 'Entdecken',
      'navSettings': 'Einstellungen',
      'settingsTitle': 'Einstellungen',
      'languageTitle': 'Sprache',
      'exploreTitle': 'Entdecken',
      'allSongs': 'Alle Titel',
      'favorites': 'Favoriten',
      'recentlyAdded': 'Zuletzt hinzugefügt',
      'recentlyPlayed': 'Zuletzt gespielt',
      'mostPlayed': 'Meistgespielt',
      'notPlayed': 'Nicht gespielt',
      'listeningRecap': 'Musik-Rückblick',
      'recap': 'Rückblick',
      'allTime': 'Gesamt',
      'thisWeek': 'Diese Woche',
      'queueEmptyTitle': 'Warteschlange ist leer',
      'newQueue': 'Neue Warteschlange',
      'clearQueue': 'Leeren',
      'deleteQueue': 'Löschen',
      'browseSongs': 'Titel durchsuchen',
      'searchInQueue': 'In Warteschlange suchen...',
      'searchInList': 'In dieser Liste suchen...',
      'songInfo': 'Titelinfos',
      'playNext': 'Als Nächstes spielen',
      'addToPlaylists': 'Zu Playlists hinzufügen',
      'editTags': 'Tags bearbeiten',
      'share': 'Teilen',
      'cancel': 'Abbrechen',
      'save': 'Speichern',
      'add': 'Hinzufügen',
      'done': 'Fertig',
      'create': 'Erstellen',
      'rename': 'Umbenennen',
      'delete': 'Löschen',
    },
  );

  static const AppStrings japanese = AppStrings(
    code: 'ja',
    name: '日本語',
    translations: {
      'navQueue': 'キュー',
      'navPlaylists': 'プレイリスト',
      'navExplore': '探索',
      'navSettings': '設定',
      'settingsTitle': '設定',
      'languageTitle': '言語',
      'exploreTitle': '探索',
      'allSongs': 'すべての曲',
      'favorites': 'お気に入り',
      'recentlyAdded': '最近追加',
      'recentlyPlayed': '最近再生',
      'mostPlayed': 'よく再生する曲',
      'notPlayed': '未再生',
      'listeningRecap': '再生リキャップ',
      'recap': 'リキャップ',
      'allTime': '全期間',
      'thisWeek': '今週',
      'queueEmptyTitle': 'キューは空です',
      'newQueue': '新しいキュー',
      'renameQueue': 'キュー名を変更',
      'clearQueue': 'キューをクリア',
      'deleteQueue': 'キューを削除',
      'songInfo': '曲情報',
      'playNext': '次に再生',
      'addToPlaylists': 'プレイリストに追加',
      'editTags': 'タグを編集',
      'share': '共有',
      'cancel': 'キャンセル',
      'save': '保存',
      'add': '追加',
      'done': '完了',
      'create': '作成',
      'rename': '名前を変更',
      'delete': '削除',
    },
  );

  static const AppStrings korean = AppStrings(
    code: 'ko',
    name: '한국어',
    translations: {
      'navQueue': '대기열',
      'navPlaylists': '재생목록',
      'navExplore': '탐색',
      'navSettings': '설정',
      'settingsTitle': '설정',
      'languageTitle': '언어',
      'exploreTitle': '탐색',
      'allSongs': '모든 곡',
      'favorites': '즐겨찾기',
      'recentlyAdded': '최근 추가됨',
      'recentlyPlayed': '최근 재생됨',
      'mostPlayed': '자주 들은 곡',
      'notPlayed': '재생 안 됨',
      'listeningRecap': '청취 리캡',
      'recap': '리캡',
      'allTime': '전체 기간',
      'thisWeek': '이번 주',
      'queueEmptyTitle': '대기열이 비어 있습니다',
      'newQueue': '새 대기열',
      'songInfo': '곡 정보',
      'playNext': '다음에 재생',
      'addToPlaylists': '재생목록에 추가',
      'share': '공유',
      'cancel': '취소',
      'save': '저장',
      'add': '추가',
      'done': '완료',
    },
  );

  static const List<AppStrings> supported = [
    english,
    indonesian,
    spanish,
    french,
    german,
    japanese,
    korean,
  ];

  static AppStrings of(String code) {
    for (final s in supported) {
      if (s.code == code) return s;
    }
    return english;
  }

  /// Dynamic translation completion percentage compared to English base keys.
  int get completionPercent {
    if (code == 'en') return 100;
    final total = _en.length;
    final done = _translations.keys.where(_en.containsKey).length;
    return ((done / total) * 100).round().clamp(0, 100);
  }

  /// Shows plain language name at 100%, or "Name (XX%)" when partially translated.
  String get displayName {
    final pct = completionPercent;
    return pct >= 100 ? name : '$name ($pct%)';
  }

  String t(String key) => _translations[key] ?? _en[key] ?? key;

  String periodLabel(String periodName) {
    switch (periodName) {
      case 'allTime':
        return allTime;
      case 'thisYear':
        return thisYear;
      case 'past12Months':
        return past12Months;
      case 'pastWeek':
        return pastWeek;
      default:
        return allTime;
    }
  }

  String pastDaysLabel(int? days) {
    if (days == null) return allTime;
    if (days == 1) return t('past1Day');
    return t('pastNDays').replaceAll('{n}', '$days');
  }

  String monthName(int month) {
    final m = month.clamp(1, 12);
    return t('month$m');
  }

  String songsCount(int count) =>
      '$count ${count == 1 ? t('songSingular') : t('songPlural')}';

  String tracksCount(int count) => '$count ${t('tracksLabel')}';

  String notifSeekTitle(int sec) =>
      t('notifSeekTitle').replaceAll('{s}', '$sec');

  String get navQueue => t('navQueue');
  String get navPlaylists => t('navPlaylists');
  String get navExplore => t('navExplore');
  String get navSettings => t('navSettings');
  String get settingsTitle => t('settingsTitle');
  String get settingsSubtitle => t('settingsSubtitle');
  String get languageTitle => t('languageTitle');
  String get languageSubtitle => t('languageSubtitle');
  String get exploreTitle => t('exploreTitle');
  String get exploreSubtitle => t('exploreSubtitle');
  String get allSongs => t('allSongs');
  String get favorites => t('favorites');
  String get recentlyAdded => t('recentlyAdded');
  String get recentlyPlayed => t('recentlyPlayed');
  String get mostPlayed => t('mostPlayed');
  String get notPlayed => t('notPlayed');
  String get listeningRecap => t('listeningRecap');
  String get recapSubtitle => t('recapSubtitle');
  String get recap => t('recap');
  String get filterByDaysHint => t('filterByDaysHint');
  String get weekMonthAllTimeHint => t('weekMonthAllTimeHint');
  String get shuffleAll => t('shuffleAll');
  String get noMatchingSongs => t('noMatchingSongs');

  String get allTime => t('allTime');
  String get thisYear => t('thisYear');
  String get past12Months => t('past12Months');
  String get pastWeek => t('pastWeek');
  String get thisWeek => t('thisWeek');

  String get queueEmptyTitle => t('queueEmptyTitle');
  String get queueEmptySubtitle => t('queueEmptySubtitle');
  String get queuesTitle => t('queuesTitle');
  String get queuesAndPlaylists => t('queuesAndPlaylists');
  String get multipleQueues => t('multipleQueues');
  String get smartCollections => t('smartCollections');
  String get customPlaylists => t('customPlaylists');
  String get emptyPlaylistsHint => t('emptyPlaylistsHint');
  String get newQueue => t('newQueue');
  String get newIndependentQueue => t('newIndependentQueue');
  String get queueNameHint => t('queueNameHint');
  String get newPlaylist => t('newPlaylist');
  String get playlistNameHint => t('playlistNameHint');
  String get renamePlaylist => t('renamePlaylist');
  String get renameQueue => t('renameQueue');
  String get clearQueue => t('clearQueue');
  String get deleteQueue => t('deleteQueue');
  String get browseSongs => t('browseSongs');
  String get searchInQueue => t('searchInQueue');
  String get searchInList => t('searchInList');
  String get noTracksYet => t('noTracksYet');
  String get playAll => t('playAll');

  String get songInfo => t('songInfo');
  String get playNext => t('playNext');
  String get addToCurrentQueue => t('addToCurrentQueue');
  String get addToAQueue => t('addToAQueue');
  String get addToPlaylists => t('addToPlaylists');
  String get removeFromPlaylists => t('removeFromPlaylists');
  String get editTags => t('editTags');
  String get share => t('share');
  String get hideFromLibrary => t('hideFromLibrary');
  String get cancel => t('cancel');
  String get save => t('save');
  String get add => t('add');
  String get remove => t('remove');
  String get done => t('done');
  String get create => t('create');
  String get rename => t('rename');
  String get delete => t('delete');
  String get shuffle => t('shuffle');

  String get secAppearanceTitle => t('secAppearanceTitle');
  String get secAppearanceSub => t('secAppearanceSub');
  String get secAudioTitle => t('secAudioTitle');
  String get secAudioSub => t('secAudioSub');
  String get secLyricsTitle => t('secLyricsTitle');
  String get secLyricsSub => t('secLyricsSub');
  String get secLibraryTitle => t('secLibraryTitle');
  String get secLibrarySub => t('secLibrarySub');
  String get secInterfaceTitle => t('secInterfaceTitle');
  String get secInterfaceSub => t('secInterfaceSub');
  String get secBackupTitle => t('secBackupTitle');
  String get secBackupSub => t('secBackupSub');

  String get visualizerTitle => t('visualizerTitle');
  String get visualizerSub => t('visualizerSub');
  String get grantLiveBeatSync => t('grantLiveBeatSync');
  String get notifSeekSub => t('notifSeekSub');
  String get notifCloseTitle => t('notifCloseTitle');
  String get notifCloseSub => t('notifCloseSub');
  String get swipeGesturesTitle => t('swipeGesturesTitle');
  String get swipeGesturesSub => t('swipeGesturesSub');

  String get exportJson => t('exportJson');
  String get importJson => t('importJson');
  String get exportPlayStatsCsv => t('exportPlayStatsCsv');
  String get autoDailyBackupTitle => t('autoDailyBackupTitle');
  String get autoDailyBackupSub => t('autoDailyBackupSub');
  String get lastSaved => t('lastSaved');
  String get restoreLatestBackup => t('restoreLatestBackup');
  String get whatsNewChangelog => t('whatsNewChangelog');
}
