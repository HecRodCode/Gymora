import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/warm_up_loader.dart';
import '../domain/warm_up.dart';

final warmUpProvider = FutureProvider<WarmUp>((ref) => loadWarmUp(rootBundle));
