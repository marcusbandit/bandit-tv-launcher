import 'package:flauncher/providers/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("versions are compared by number, not by text", () {
    expect(UpdateService.isNewer("1.10.0", "1.9.9"), true);
    expect(UpdateService.isNewer("1.2.1", "1.2.0"), true);
    expect(UpdateService.isNewer("1.2.0", "1.2.0"), false);
    expect(UpdateService.isNewer("1.1.9", "1.2.0"), false);
  });
}
