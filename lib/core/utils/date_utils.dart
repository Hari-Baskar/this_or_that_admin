import 'package:intl/intl.dart';

class WeekIdentifier {
  static String getSelectedWeekKey([DateTime? date]) {
    final now = date ?? DateTime.now();
    
    // Find Monday of the current week
    final daysSinceMonday = (now.weekday - DateTime.monday) % 7;
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: daysSinceMonday));
    
    // Find Sunday of the current week
    final sunday = monday.add(const Duration(days: 6));
    
    final formatter = DateFormat('yyyy-MM-dd');
    return "${formatter.format(monday)}_${formatter.format(sunday)}";
  }
}
