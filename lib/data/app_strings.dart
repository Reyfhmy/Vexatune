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
    'allSongs': 'All songs',
    'favorites': 'Favorites',
    'recentlyAdded': 'Recently added',
    'recentlyPlayed': 'Recently played',
    'mostPlayed': 'Most played',
    'notPlayed': 'Not played',
    'listeningRecap': 'Listening Recap',
    'recapSubtitle': 'Shareable Top Songs & Artists cards - PNG or CSV',
    'queueEmptyTitle': 'Your queue is empty',
    'queueEmptySubtitle':
        'Add songs from Explore or Playlists, or create a new queue.',
    'newQueue': 'New Queue',
    'renameQueue': 'Rename queue',
    'clearQueue': 'Clear queue',
    'deleteQueue': 'Delete queue',
    'browseSongs': 'Browse songs',
    'searchInQueue': 'Search in this queue...',
    'searchInList': 'Search in this list...',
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
    'queuesTitle': 'Queues',
    'shuffle': 'Shuffle',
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
      'allSongs': 'Semua lagu',
      'favorites': 'Favorit',
      'recentlyAdded': 'Baru ditambahkan',
      'recentlyPlayed': 'Terakhir diputar',
      'mostPlayed': 'Paling sering diputar',
      'notPlayed': 'Belum diputar',
      'listeningRecap': 'Rekap Musik',
      'recapSubtitle': 'Kartu Lagu & Artis Teratas - PNG atau CSV',
      'queueEmptyTitle': 'Antrean masih kosong',
      'queueEmptySubtitle':
          'Tambahkan lagu dari Jelajahi atau Playlist, atau buat antrean baru.',
      'newQueue': 'Antrean Baru',
      'renameQueue': 'Ubah nama antrean',
      'clearQueue': 'Kosongkan antrean',
      'deleteQueue': 'Hapus antrean',
      'browseSongs': 'Lihat lagu',
      'searchInQueue': 'Cari di antrean ini...',
      'searchInList': 'Cari di daftar ini...',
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
      'queuesTitle': 'Antrean',
      'shuffle': 'Acak',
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
      'queueEmptyTitle': 'Tu cola está vacía',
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
      'queuesTitle': 'Colas',
      'shuffle': 'Aleatorio',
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
      'queueEmptyTitle': 'Votre file est vide',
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
      'queuesTitle': 'Files',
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
  String get queueEmptyTitle => t('queueEmptyTitle');
  String get queueEmptySubtitle => t('queueEmptySubtitle');
  String get newQueue => t('newQueue');
  String get renameQueue => t('renameQueue');
  String get clearQueue => t('clearQueue');
  String get deleteQueue => t('deleteQueue');
  String get browseSongs => t('browseSongs');
  String get searchInQueue => t('searchInQueue');
  String get searchInList => t('searchInList');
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
  String get queuesTitle => t('queuesTitle');
  String get shuffle => t('shuffle');
}
