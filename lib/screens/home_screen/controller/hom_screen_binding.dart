import 'package:get/get.dart';

import 'home_screen_controller.dart';

class HomScreenBinding extends Binding {
  @override
  List<Bind> dependencies() => [Bind.lazyPut(() => HomeScreenController())];
}
