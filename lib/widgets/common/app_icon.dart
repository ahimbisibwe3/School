import 'package:material_ui/material_ui.dart';

/// A full-colour icon bundled as a PNG asset (Fluent Emoji, Fluent Emoji Flat
/// and Flat Color Icons, all MIT licensed; see assets/icons/LICENSES.md).
class AppIconData {
  final String asset;
  const AppIconData(this.asset);
}

/// The coloured icons chosen for the app. Anything not listed here stays a
/// Material [Icons] glyph.
class AppIcons {
  AppIcons._();

  static const graduationCap = AppIconData('assets/icons/ic_graduation_cap.png');
  static const openBook = AppIconData('assets/icons/ic_open_book.png');
  static const books = AppIconData('assets/icons/ic_books.png');
  static const clipboard = AppIconData('assets/icons/ic_clipboard.png');
  static const checkBoxWithCheck = AppIconData('assets/icons/ic_check_box_with_check.png');
  static const memo = AppIconData('assets/icons/ic_memo.png');
  static const sportsMedal = AppIconData('assets/icons/ic_sports_medal.png');
  static const barChart = AppIconData('assets/icons/ic_bar_chart.png');
  static const lightBulb = AppIconData('assets/icons/ic_light_bulb.png');
  static const businessman = AppIconData('assets/icons/ic_businessman.png');
  static const conferenceCall = AppIconData('assets/icons/ic_conference_call.png');
  static const student = AppIconData('assets/icons/ic_student.png');
  static const teacher = AppIconData('assets/icons/ic_teacher.png');
  static const officeWorker = AppIconData('assets/icons/ic_office_worker.png');
  static const identificationCard = AppIconData('assets/icons/ic_identification_card.png');
  static const birthdayCake = AppIconData('assets/icons/ic_birthday_cake.png');
  static const soccerBall = AppIconData('assets/icons/ic_soccer_ball.png');
  static const moneyWithWings = AppIconData('assets/icons/ic_money_with_wings.png');
  static const moneyBag = AppIconData('assets/icons/ic_money_bag.png');
  static const bank = AppIconData('assets/icons/ic_bank.png');
  static const advertising = AppIconData('assets/icons/ic_advertising.png');
  static const comments = AppIconData('assets/icons/ic_comments.png');
  static const feedback = AppIconData('assets/icons/ic_feedback.png');
  static const bell = AppIconData('assets/icons/ic_bell.png');
  static const sms = AppIconData('assets/icons/ic_sms.png');
  static const mobilePhone = AppIconData('assets/icons/ic_mobile_phone.png');
  static const spiralCalendar = AppIconData('assets/icons/ic_spiral_calendar.png');
  static const alarmClock = AppIconData('assets/icons/ic_alarm_clock.png');
  static const overtime = AppIconData('assets/icons/ic_overtime.png');
  static const hourglassNotDone = AppIconData('assets/icons/ic_hourglass_not_done.png');
  static const pageFacingUp = AppIconData('assets/icons/ic_page_facing_up.png');
  static const openFileFolder = AppIconData('assets/icons/ic_open_file_folder.png');
  static const paperclip = AppIconData('assets/icons/ic_paperclip.png');
  static const camera = AppIconData('assets/icons/ic_camera.png');
  static const print = AppIconData('assets/icons/ic_print.png');
  static const package = AppIconData('assets/icons/ic_package.png');
  static const hospital = AppIconData('assets/icons/ic_hospital.png');
  static const pill = AppIconData('assets/icons/ic_pill.png');
  static const balanceScale = AppIconData('assets/icons/ic_balance_scale.png');
  static const prohibited = AppIconData('assets/icons/ic_prohibited.png');
  static const gear = AppIconData('assets/icons/ic_gear.png');
  static const house = AppIconData('assets/icons/ic_house.png');
  static const locked = AppIconData('assets/icons/ic_locked.png');
  static const unlocked = AppIconData('assets/icons/ic_unlocked.png');
  static const key = AppIconData('assets/icons/ic_key.png');
  static const shield = AppIconData('assets/icons/ic_shield.png');
  static const information = AppIconData('assets/icons/ic_information.png');
  static const highPriority = AppIconData('assets/icons/ic_high_priority.png');
  static const checkMarkButton = AppIconData('assets/icons/ic_check_mark_button.png');
  static const faq = AppIconData('assets/icons/ic_faq.png');
  static const magnifyingGlassTiltedLeft = AppIconData('assets/icons/ic_magnifying_glass_tilted_left.png');
  static const pencil = AppIconData('assets/icons/ic_pencil.png');
  static const globeShowingEuropeAfrica = AppIconData('assets/icons/ic_globe_showing_europe_africa.png');
  // Person icons with a green plus badge, for the add / register / invite buttons.
  static const studentAdd = AppIconData('assets/icons/ic_student_add.png');
  static const staffAdd = AppIconData('assets/icons/ic_office_worker_add.png');
  static const teacherAdd = AppIconData('assets/icons/ic_teacher_add.png');
  static const personAdd = AppIconData('assets/icons/ic_businessman_add.png');
}

/// Draws either a coloured [AppIconData] or a plain Material [IconData], so
/// screens can move over one icon at a time. Colour icons keep their own
/// colours; [color] only applies to Material icons.
class AppIcon extends StatelessWidget {
  final Object icon;
  final double size;
  final Color? color;

  const AppIcon(this.icon, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    final i = icon;
    if (i is AppIconData) {
      // Align loosens the parent's minimum size (a TextField prefix, an
      // IconButton) so the picture stays [size] and is centred, as a Material
      // Icon is, instead of being stretched to fill the slot.
      return Align(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: size,
          child: Image.asset(
            i.asset,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      );
    }
    return Icon(i as IconData, size: size, color: color);
  }
}
