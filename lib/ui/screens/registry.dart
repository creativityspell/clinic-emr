import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import 'appts_screen.dart';
import 'desk_screen.dart';
import 'dispensary_screen.dart';
import 'maternity_screen.dart';
import 'patients_screen.dart';
import 'queue_screen.dart';
import 'visit_screen.dart';
import 'ward_screen.dart';

Widget buildScreen(BuildContext context, String name) {
  if (!app.allowed.contains(name)) name = 'queue';
  switch (name) {
    case 'appts':
      return ApptsScreen();
    case 'reg':
      return patientsScreen(context);
    case 'visit':
      return visitScreen(context);
    case 'maternity':
      return maternityScreen(context);
    case 'ward':
      return wardScreen(context);
    case 'surgery':
      return SurgeryScreen();
    case 'dispensary':
      return DispensaryScreen();
    case 'desk':
      return deskScreen(context);
    default:
      return queueScreen(context);
  }
}
