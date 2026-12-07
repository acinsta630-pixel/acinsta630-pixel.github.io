// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appName => 'مدیر فایل حرفه‌ای';

  @override
  String get up => 'بالا';

  @override
  String get refresh => 'بازخوانی';

  @override
  String get newFolder => 'پوشه جدید';

  @override
  String get rename => 'تغییر نام';

  @override
  String get delete => 'حذف';

  @override
  String get copy => 'کپی';

  @override
  String get cut => 'برش';

  @override
  String get paste => 'چسباندن';

  @override
  String get compress => 'فشرده‌سازی';

  @override
  String get extract => 'استخراج';

  @override
  String get search => 'جستجو';

  @override
  String get searchHint => 'جستجوی فایل و پوشه';

  @override
  String get searchResults => 'نتایج جستجو';

  @override
  String get noResults => 'نتیجه‌ای یافت نشد';

  @override
  String get sortBy => 'مرتب‌سازی';

  @override
  String get name => 'نام';

  @override
  String get size => 'اندازه';

  @override
  String get date => 'تاریخ';

  @override
  String get type => 'نوع';

  @override
  String get ascending => 'صعودی';

  @override
  String get descending => 'نزولی';

  @override
  String get showHidden => 'نمایش پنهان‌ها';

  @override
  String get theme => 'پوسته';

  @override
  String get dark => 'تیره';

  @override
  String get light => 'روشن';

  @override
  String get system => 'سیستم';

  @override
  String get language => 'زبان';

  @override
  String get english => 'انگلیسی';

  @override
  String get persian => 'فارسی';

  @override
  String get bookmarks => 'نشان‌شده‌ها';

  @override
  String get recents => 'اخیراً بازشده';

  @override
  String get operations => 'عملیات‌ها';

  @override
  String get noOperations => 'هنوز عملیاتی انجام نشده';

  @override
  String get emptyFolder => 'این پوشه خالی است';

  @override
  String get errorLoading => 'باز کردن این پوشه ممکن نشد';

  @override
  String itemsSelected(int count) {
    return '$count مورد انتخاب شد';
  }

  @override
  String get confirmDeleteTitle => 'حذف موارد؟';

  @override
  String confirmDeleteBody(int count) {
    return '$count مورد حذف خواهد شد. این عمل قابل بازگشت نیست.';
  }

  @override
  String get deleteToTrash => 'انتقال به سطل زباله';

  @override
  String get deletePermanently => 'حذف دائمی';

  @override
  String get folderName => 'نام پوشه';

  @override
  String get newName => 'نام جدید';

  @override
  String get archiveName => 'نام آرشیو';

  @override
  String get cancel => 'لغو';

  @override
  String get ok => 'تأیید';

  @override
  String get open => 'باز کردن';

  @override
  String get openWithSystem => 'باز کردن با سیستم';

  @override
  String get preview => 'پیش‌نمایش';

  @override
  String get previewNotSupported => 'پیش‌نمایش این فایل در دسترس نیست';

  @override
  String get copiedPath => 'مسیر کپی شد';

  @override
  String get copyPath => 'کپی مسیر';

  @override
  String get modified => 'تاریخ تغییر';

  @override
  String get path => 'مسیر';

  @override
  String get file => 'فایل';

  @override
  String get folder => 'پوشه';

  @override
  String get copying => 'در حال کپی…';

  @override
  String get moving => 'در حال انتقال…';

  @override
  String get deleting => 'در حال حذف…';

  @override
  String get compressing => 'در حال فشرده‌سازی…';

  @override
  String get extracting => 'در حال استخراج…';

  @override
  String get done => 'انجام شد';

  @override
  String get failed => 'ناموفق';

  @override
  String get queued => 'در صف';

  @override
  String get running => 'در حال اجرا';

  @override
  String get dualPane => 'دو صفحه‌ای';

  @override
  String get listView => 'نمای فهرست';

  @override
  String get gridView => 'نمای شبکه‌ای';

  @override
  String get addToBookmarks => 'افزودن نشان';

  @override
  String get removeBookmark => 'حذف نشان';

  @override
  String get selectAll => 'انتخاب همه';

  @override
  String get clearSelection => 'لغو انتخاب';

  @override
  String get storage => 'حافظه';

  @override
  String get addBookmarkFailed => 'افزودن نشان ممکن نشد';

  @override
  String get bookmarkExists => 'قبلاً نشان شده';
}
