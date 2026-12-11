// RoleSelectScreen (Member 1's file) still calls TeacherHomeScreen(api: ...).
// This alias points it at the new TeacherShell, so you don't have to edit their file.
import 'teacher_shell.dart';

export 'teacher_shell.dart';

typedef TeacherHomeScreen = TeacherShell;