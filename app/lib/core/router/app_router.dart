import 'package:go_router/go_router.dart';
import 'package:minusic/features/onboarding/ui/permission_gate.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (context, state) => const PermissionGate())],
  );
}
