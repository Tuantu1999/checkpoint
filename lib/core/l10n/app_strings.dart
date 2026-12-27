import 'package:flutter/material.dart';

class AppStrings {
  final Locale locale;
  const AppStrings(this.locale);

  String get code => locale.languageCode;
  bool get isVi => code == 'vi';

  static const supported = [Locale('en'), Locale('vi')];

  static const Map<String, Map<String, String>> _values = {
    'app_name': {'en': 'Checkpoint', 'vi': 'Checkpoint'},
    'slogan': {'en': 'Track Your Time. Own Your Value.', 'vi': 'Theo dõi thời gian. Nắm giá trị của bạn.'},
    'home': {'en': 'Home', 'vi': 'Trang chủ'},
    'calendar': {'en': 'Calendar', 'vi': 'Lịch'},
    'salary': {'en': 'Salary', 'vi': 'Lương'},
    'insights': {'en': 'Insights', 'vi': 'Thống kê'},
    'settings': {'en': 'Settings', 'vi': 'Cài đặt'},
    'language': {'en': 'Language', 'vi': 'Ngôn ngữ'},
    'english': {'en': 'English', 'vi': 'Tiếng Anh'},
    'vietnamese': {'en': 'Vietnamese', 'vi': 'Tiếng Việt'},
    'save': {'en': 'Save', 'vi': 'Lưu'},
    'cancel': {'en': 'Cancel', 'vi': 'Hủy'},
    'edit': {'en': 'Edit', 'vi': 'Sửa'},
    'delete': {'en': 'Delete', 'vi': 'Xóa'},
    'remove': {'en': 'Remove', 'vi': 'Gỡ'},
    'reason_required': {'en': 'Reason is required.', 'vi': 'Vui lòng nhập lý do.'},
    'invalid_time': {'en': 'Invalid time format. Use HH:mm.', 'vi': 'Sai định dạng giờ. Dùng HH:mm.'},
    'edit_check_in': {'en': 'Edit Check-in', 'vi': 'Sửa giờ Check-in'},
    'edit_check_out': {'en': 'Edit Check-out', 'vi': 'Sửa giờ Check-out'},
    'time_hhmm': {'en': 'Time (HH:mm)', 'vi': 'Giờ (HH:mm)'},
    'reason': {'en': 'Reason (required)', 'vi': 'Lý do (bắt buộc)'},
    'edit_checkin_checkout_only': {'en': 'Only Check-in/Check-out can be edited. Out/In remains unchanged.', 'vi': 'Chỉ được sửa Check-in/Check-out. Out/In giữ nguyên như hiện trạng.'},
    'attendance_timeline': {'en': 'Attendance timeline', 'vi': 'Dòng thời gian chấm công'},
    'no_attendance_events': {'en': 'No attendance events recorded.', 'vi': 'Chưa có sự kiện chấm công.'},
    'day_summary': {'en': 'Day summary', 'vi': 'Tóm tắt ngày'},
    'actions': {'en': 'Actions', 'vi': 'Thao tác'},
    'add_leave': {'en': 'Add leave', 'vi': 'Thêm nghỉ phép'},
    'correction': {'en': 'Correction', 'vi': 'Hiệu chỉnh'},
    'correction_note': {'en': 'Corrections and deletions require confirmation. Out/In cannot be edited.', 'vi': 'Hiệu chỉnh/xóa cần xác nhận. Out/In không thể sửa.'},
    'check_in': {'en': 'Check-in', 'vi': 'Check-in'},
    'check_out': {'en': 'Check-out', 'vi': 'Check-out'},
    'total_working': {'en': 'Total working', 'vi': 'Tổng giờ làm'},
    'total_out': {'en': 'Total Out', 'vi': 'Tổng Out'},
    'out_sessions': {'en': 'Out sessions', 'vi': 'Số lần Out'},
    'gps_last': {'en': 'GPS (last)', 'vi': 'GPS (cuối)'},
    'leave': {'en': 'Leave', 'vi': 'Nghỉ phép'},
    'none': {'en': 'None', 'vi': 'Không'},
    'remove_event_title': {'en': 'Remove event?', 'vi': 'Xóa sự kiện?'},
    'remove_event_body': {'en': 'This will remove the attendance event from the day record. This action is not silent and should be used only for corrections.', 'vi': 'Thao tác này sẽ xóa sự kiện chấm công khỏi ngày này. Chỉ dùng khi cần hiệu chỉnh.'},
    'attendance_correction': {'en': 'Attendance correction', 'vi': 'Hiệu chỉnh chấm công'},
    'event_type': {'en': 'Event type', 'vi': 'Loại sự kiện'},
    'welcome_back': {'en': 'Welcome back', 'vi': 'Chào mừng trở lại'},
    'sign_in': {'en': 'Sign in', 'vi': 'Đăng nhập'},
    'email': {'en': 'Email', 'vi': 'Email'},
    'password': {'en': 'Password', 'vi': 'Mật khẩu'},
    'use_demo_account': {'en': 'Use demo account', 'vi': 'Dùng tài khoản demo'},
    'create_account': {'en': 'Create account', 'vi': 'Tạo tài khoản'},
    'dont_have_account': {'en': "Don't have an account? ", 'vi': 'Chưa có tài khoản? '},
    'create_one': {'en': 'Create one', 'vi': 'Tạo ngay'},
    'see_how_it_works': {'en': 'See how it works', 'vi': 'Xem cách hoạt động'},
    'forgot_password': {'en': 'Forgot password?', 'vi': 'Quên mật khẩu?'},
    'email_required': {'en': 'Email is required', 'vi': 'Vui lòng nhập email'},
    'password_required': {'en': 'Password is required', 'vi': 'Vui lòng nhập mật khẩu'},
    'logout': {'en': 'Log out', 'vi': 'Đăng xuất'},
    'profile': {'en': 'Profile', 'vi': 'Hồ sơ'},
    'appearance': {'en': 'Appearance', 'vi': 'Giao diện'},
    'system': {'en': 'System', 'vi': 'Hệ thống'},
    'light': {'en': 'Light', 'vi': 'Sáng'},
    'dark': {'en': 'Dark', 'vi': 'Tối'},
    'notifications': {'en': 'Notifications', 'vi': 'Thông báo'},
    'data_privacy': {'en': 'Data & privacy', 'vi': 'Dữ liệu & quyền riêng tư'},
    'about': {'en': 'About', 'vi': 'Giới thiệu'},
    'reset_demo_data': {'en': 'Reset demo data', 'vi': 'Đặt lại dữ liệu demo'},
    'todays_attendance': {'en': "Today's attendance", 'vi': 'Chấm công hôm nay'},
    'quick_actions': {'en': 'Quick actions', 'vi': 'Thao tác nhanh'},
    'gps_tap_only': {'en': 'GPS is captured only when you tap an action.', 'vi': 'GPS chỉ được lấy khi bạn bấm thao tác.'},
    'monthly_summary': {'en': 'Monthly summary', 'vi': 'Tổng kết tháng'},
    'review_lock': {'en': 'Review & Lock', 'vi': 'Xem xét & Khóa'},
    'office_gps': {'en': 'Office & GPS', 'vi': 'Văn phòng & GPS'},
    'this_month': {'en': 'This month', 'vi': 'Tháng này'},
  };

  String t(String key) {
    final entry = _values[key];
    if (entry == null) return key;
    return entry[code] ?? entry['en'] ?? key;
  }
}
