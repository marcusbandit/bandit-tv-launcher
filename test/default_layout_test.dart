import 'package:flauncher/default_layout.dart';
import 'package:flauncher/models/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  App app(String packageName) => App(packageName: packageName, name: packageName, version: "1", hidden: false);
  List<String> main(List<String> installed) =>
      DefaultLayout.of(installed.map(app)).main.map((app) => app.packageName).toList();

  test("YouTube gets a tile when SmartTube is missing", () {
    expect(main(["com.netflix.ninja", App.youTube]), ["com.netflix.ninja", App.youTube]);
  });

  test("SmartTube takes YouTube's tile", () {
    expect(main([App.youTube, "org.smarttube.stable"]), ["org.smarttube.stable"]);
  });

  test("only one SmartTube gets a tile", () {
    expect(main(["org.smarttube.beta", App.youTube, "org.smarttube.stable"]), ["org.smarttube.beta"]);
  });
}
