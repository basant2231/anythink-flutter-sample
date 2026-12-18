import 'package:flutter/material.dart';

import 'app.dart';
import 'di.dart';

void main() {
  runApp(AnythinkNotesApp(dependencies: AppDependencies.production()));
}
