// Arduino Nano 2サーボ時計コントローラ (Processing側)
// 1秒ごとに現在時刻の「分」「秒」を 0〜180度 に変換し、
// シリアル通信で Arduino Nano へ送信します。
// 送信フォーマット: "M<分角度>,S<秒角度>\n" (例: M90,S180)

import processing.serial.*;

Serial arduinoPort;
String portName = "Not Connected (Simulation Mode)";
boolean isConnected = false;

int lastSecond = -1;
int minAngle = 0;
int secAngle = 0;

void setup() {
  size(800, 600);
  frameRate(30);
  smooth(4);

  connectArduino();
}

void connectArduino() {
  String[] ports = Serial.list();
  if (ports.length > 0) {
    // MacのArduino Nano (usbserial / usbmodem) を優先検索
    String targetPort = ports[0];
    for (String p : ports) {
      if (p.contains("usbserial") || p.contains("usbmodem") || p.contains("COM")) {
        targetPort = p;
        break;
      }
    }
    try {
      arduinoPort = new Serial(this, targetPort, 9600);
      portName = targetPort;
      isConnected = true;
    } catch (Exception e) {
      portName = "Connection Failed (Simulation Mode)";
      isConnected = false;
    }
  } else {
    portName = "No Serial Port Found (Simulation Mode)";
    isConnected = false;
  }
}

void draw() {
  background(20, 24, 34);

  int m = minute();
  int s = second();

  // 秒が変わったタイミングで角度を更新・送信
  if (s != lastSecond) {
    lastSecond = s;
    minAngle = round(map(m, 0, 59, 0, 180));
    secAngle = round(map(s, 0, 59, 0, 180));

    if (isConnected && arduinoPort != null) {
      String cmd = "M" + minAngle + ",S" + secAngle + "\n";
      arduinoPort.write(cmd);
    }
  }

  // アナログ時計プレビューの描画
  drawClockPreview(width / 2.0, height / 2.0 + 20, 180, m, s);

  // ステータス表示
  drawStatusHUD(m, s);
}

void drawClockPreview(float cx, float cy, float r, int m, int s) {
  pushMatrix();
  translate(cx, cy);

  // 文字盤
  fill(30, 36, 50);
  stroke(80, 100, 140);
  strokeWeight(3);
  ellipse(0, 0, r * 2, r * 2);

  // 60個の目盛り
  for (int i = 0; i < 60; i++) {
    float a = map(i, 0, 60, -HALF_PI, TWO_PI - HALF_PI);
    boolean isMajor = (i % 5 == 0);
    float rIn = isMajor ? r - 18 : r - 10;
    stroke(isMajor ? 220 : 120);
    strokeWeight(isMajor ? 2.5 : 1);
    line(cos(a) * rIn, sin(a) * rIn, cos(a) * (r - 4), sin(a) * (r - 4));
  }

  // 分針
  float mAngle = map(m, 0, 60, -HALF_PI, TWO_PI - HALF_PI);
  stroke(100, 190, 255);
  strokeWeight(5);
  line(0, 0, cos(mAngle) * (r * 0.68), sin(mAngle) * (r * 0.68));

  // 秒針
  float sAngle = map(s, 0, 60, -HALF_PI, TWO_PI - HALF_PI);
  stroke(255, 110, 90);
  strokeWeight(2);
  line(0, 0, cos(sAngle) * (r * 0.85), sin(sAngle) * (r * 0.85));

  // 中心ピン
  noStroke();
  fill(240);
  ellipse(0, 0, 12, 12);

  popMatrix();
}

void drawStatusHUD(int m, int s) {
  fill(235, 240, 255);
  textAlign(LEFT, TOP);
  textSize(18);
  text("Arduino Nano Servo Clock", 24, 20);

  textSize(13);
  fill(isConnected ? color(120, 235, 150) : color(255, 180, 100));
  text("Serial : " + portName, 24, 50);

  fill(200, 210, 230);
  text(String.format("Time   : %02d:%02d:%02d", hour(), m, s), 24, 72);
  text("Min Servo (D9)  : " + minAngle + " deg", 24, 94);
  text("Sec Servo (D10) : " + secAngle + " deg", 24, 114);
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    if (arduinoPort != null) {
      arduinoPort.stop();
    }
    connectArduino();
  }
}
