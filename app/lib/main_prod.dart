import 'package:vytor_ai/bootstrap.dart';
import 'package:vytor_ai/core/constants/env.dart';

/// flutter run --flavor prod -t lib/main_prod.dart
Future<void> main() => bootstrap(Env.prod());
