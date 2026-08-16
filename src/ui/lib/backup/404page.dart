// 404page.dart
import 'package:flutter/material.dart';
import 'windows_setting.dart' as win;
import 'Animation.dart' as anim;

const double inf = 999999999.0;
const double pi = 3.1415;
const TextStyle default_style = TextStyle(
  color: Colors.black,
  fontSize: 20,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.normal,
  fontFamily: "MiSans",
);

TextEditingController host = TextEditingController();

void main() async {
  await win.init();
  runApp(MaterialApp(home: Scaffold(body: Erro_page())));
}

class _Background extends StatelessWidget {
  const _Background({super.key});

  @override
  Widget build(BuildContext context) {
    Size screen = MediaQuery.of(context).size;

    return Stack(
      children: [
        Positioned(
          top: screen.height * 1 / 6,
          child: Container(
            width: inf,
            height: inf,
            transform: Matrix4.rotationZ(deg2rad(10)),
            decoration: BoxDecoration(color: Colors.blueGrey[50]),
          ),
        ),
        Positioned(
          top: screen.height * 10 / 19,
          left: -screen.width * 1 / 2,
          child: Container(
            width: inf,
            height: inf,
            transform: Matrix4.rotationZ(deg2rad(-10)),
            decoration: BoxDecoration(color: Colors.blueGrey[100]),
          ),
        ),
        Positioned(
          top: screen.height * 2 / 3,
          left: -screen.width * 1 / 2,
          child: Container(
            width: inf,
            height: inf,
            transform: Matrix4.rotationZ(deg2rad(5)),
            decoration: BoxDecoration(color: Colors.blueGrey[200]),
          ),
        ),
      ],
    );
  }
}

double deg2rad(double deg) {
  return deg * (pi / 180);
}

double rad2deg(double rad) {
  return rad * (180 / pi);
}

class Erro_page extends StatefulWidget {
  Erro_page({super.key});
  @override
  State<Erro_page> createState() => _Erro_page_State();
}

class _Erro_page_State extends State<Erro_page> {
  @override
  Widget build(BuildContext context) {
    Widget headline = Container(
      width: double.infinity,
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          "未能与本地服务器连接",
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            decoration: TextDecoration.none,
            fontWeight: FontWeight.normal,
            fontFamily: "MiSans",
          ),
        ),
      ),
    );
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.bounceOut,
      duration: Duration(milliseconds: 1500),
      builder: (context, value, child) {
        return Scaffold(
          body: Container(
            color: Colors.grey[50],
            child: Stack(
              children: [
                _Background(),
                Center(
                  child: Container(
                    constraints: BoxConstraints(maxHeight: 375, maxWidth: 375),
                    margin: EdgeInsets.symmetric(
                      vertical: 40 + value * 170,
                      horizontal: 30,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey,
                          spreadRadius: 1.0,
                          blurRadius: 5.0,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                headline,
                                Icon(Icons.comments_disabled, size: 70 * value),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 50,
                            right: 50,
                            bottom: 10,
                          ),
                          child: TextField(
                            controller: host,
                            decoration: InputDecoration(
                              label: Text(
                                "手动输入地址？",
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 13,
                                  decoration: TextDecoration.none,
                                  fontWeight: FontWeight.normal,
                                  fontFamily: "MiSans",
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.all(5.0),
                          alignment: Alignment.topCenter,
                          height: 80,
                          child: TextButton(
                            onPressed: () {},
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 40,
                              ),
                              child: Text(
                                "下一步",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black87,
                                  fontFamily: "MiSans",
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
