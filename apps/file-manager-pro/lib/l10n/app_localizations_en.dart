// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'File Manager Pro';

  @override
  String get up => 'Up';

  @override
  String get refresh => 'Refresh';

  @override
  String get newFolder => 'New folder';

  @override
  String get rename => 'Rename';

  @override
  String get delete => 'Delete';

  @override
  String get copy => 'Copy';

  @override
  String get cut => 'Cut';

  @override
  String get paste => 'Paste';

  @override
  String get compress => 'Compress';

  @override
  String get extract => 'Extract';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Search files and folders';

  @override
  String get searchResults => 'Search results';

  @override
  String get noResults => 'No results';

  @override
  String get sortBy => 'Sort by';

  @override
  String get name => 'Name';

  @override
  String get size => 'Size';

  @override
  String get date => 'Date';

  @override
  String get type => 'Type';

  @override
  String get ascending => 'Ascending';

  @override
  String get descending => 'Descending';

  @override
  String get showHidden => 'Show hidden';

  @override
  String get theme => 'Theme';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get system => 'System';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get persian => 'Persian';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get recents => 'Recents';

  @override
  String get operations => 'Operations';

  @override
  String get noOperations => 'No operations yet';

  @override
  String get emptyFolder => 'This folder is empty';

  @override
  String get errorLoading => 'Could not load this folder';

  @override
  String itemsSelected(int count) {
    return '$count selected';
  }

  @override
  String get confirmDeleteTitle => 'Delete items?';

  @override
  String confirmDeleteBody(int count) {
    return '$count item(s) will be deleted. This cannot be undone.';
  }

  @override
  String get deleteToTrash => 'Move to trash';

  @override
  String get deletePermanently => 'Delete permanently';

  @override
  String get folderName => 'Folder name';

  @override
  String get newName => 'New name';

  @override
  String get archiveName => 'Archive name';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get open => 'Open';

  @override
  String get openWithSystem => 'Open with system';

  @override
  String get preview => 'Preview';

  @override
  String get previewNotSupported => 'Preview is not available for this file';

  @override
  String get copiedPath => 'Path copied';

  @override
  String get copyPath => 'Copy path';

  @override
  String get modified => 'Modified';

  @override
  String get path => 'Path';

  @override
  String get file => 'File';

  @override
  String get folder => 'Folder';

  @override
  String get copying => 'Copying…';

  @override
  String get moving => 'Moving…';

  @override
  String get deleting => 'Deleting…';

  @override
  String get compressing => 'Compressing…';

  @override
  String get extracting => 'Extracting…';

  @override
  String get done => 'Done';

  @override
  String get failed => 'Failed';

  @override
  String get queued => 'Queued';

  @override
  String get running => 'In progress';

  @override
  String get dualPane => 'Dual pane';

  @override
  String get listView => 'List view';

  @override
  String get gridView => 'Grid view';

  @override
  String get addToBookmarks => 'Add bookmark';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get selectAll => 'Select all';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get storage => 'Storage';

  @override
  String get addBookmarkFailed => 'Could not add bookmark';

  @override
  String get bookmarkExists => 'Already bookmarked';
}
