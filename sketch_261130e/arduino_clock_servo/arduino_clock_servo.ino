#include <Servo.h>

// Arduino Nano 2サーボ時計スケッチ
// D9 : 分針サーボ (0〜180度)
// D10: 秒針サーボ (0〜180度)

Servo minServo;
Servo secServo;

const int MIN_SERVO_PIN = 9;
const int SEC_SERVO_PIN = 10;

String inputBuffer = "";

void setup() {
  Serial.begin(9600);
  minServo.attach(MIN_SERVO_PIN);
  secServo.attach(SEC_SERVO_PIN);

  // 初期位置 (0度)
  minServo.write(0);
  secServo.write(0);
}

void loop() {
  while (Serial.available() > 0) {
    char c = (char)Serial.read();
    if (c == '\n') {
      parseAndMove(inputBuffer);
      inputBuffer = "";
    } else if (c != '\r') {
      inputBuffer += c;
    }
  }
}

// 受信フォーマット: "M<分角度>,S<秒角度>" (例: "M90,S180")
void parseAndMove(String cmd) {
  int mIdx = cmd.indexOf('M');
  int commaIdx = cmd.indexOf(',');
  int sIdx = cmd.indexOf('S');

  if (mIdx != -1 && commaIdx != -1 && sIdx != -1 && sIdx > commaIdx) {
    int mAngle = cmd.substring(mIdx + 1, commaIdx).toInt();
    int sAngle = cmd.substring(sIdx + 1).toInt();

    mAngle = constrain(mAngle, 0, 180);
    sAngle = constrain(sAngle, 0, 180);

    minServo.write(mAngle);
    secServo.write(sAngle);
  }
}
