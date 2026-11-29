// 3D 瓶＆ボール タイマーアニメーション
// 白い地面に置かれた3Dの瓶に、1秒につき1つボールが落ちて入ります。
// 60個入ると瓶がいっぱいになり、2つ目、3つ目と瓶が増えていきます。
//
// 操作方法:
//   マウスドラッグ : カメラ回転
//   マウスホイール : ズームイン / ズームアウト
//   SPACE          : 一時停止 / 再生
//   R              : リセット

ArrayList<Jar> jars;
int currentJarIndex = 0;

// タイミング制御
int lastDropTime = 0;
int dropIntervalMs = 1000; // 1秒ごとに1個
boolean isPaused = false;

// カメラ制御
float camRotX = -0.32;
float camRotY = 0.25;
float camDist = 520;
float camTargetX = 0;

// 瓶の配置間隔
float jarSpacing = 170;

void setup() {
  size(1200, 800, P3D);
  frameRate(60);
  smooth(4);
  sphereDetail(20);

  resetSimulation();
}

void resetSimulation() {
  jars = new ArrayList<Jar>();
  jars.add(new Jar(0, 0, 0, 1));
  currentJarIndex = 0;
  camTargetX = 0;
  lastDropTime = millis();
  isPaused = false;
}

void draw() {
  background(238, 242, 248);

  // 1秒ごとにボールを追加
  if (!isPaused && millis() - lastDropTime >= dropIntervalMs) {
    lastDropTime += dropIntervalMs;
    Jar activeJar = jars.get(currentJarIndex);

    if (activeJar.balls.size() >= 60) {
      // 60個いっぱいになったら新しい瓶を追加
      currentJarIndex++;
      float nextX = currentJarIndex * jarSpacing;
      jars.add(new Jar(nextX, 0, 0, currentJarIndex + 1));
      activeJar = jars.get(currentJarIndex);
    }

    activeJar.spawnBall();
  }

  // カメラの注視点を最新の瓶へ滑らかに追従
  float desiredTargetX = currentJarIndex * jarSpacing * 0.5;
  camTargetX = lerp(camTargetX, desiredTargetX, 0.04);

  // 3Dカメラ設定
  pushMatrix();
  translate(width / 2.0, height / 2.0 + 70, 0);
  translate(0, 0, -camDist + 350);
  rotateX(camRotX);
  rotateY(camRotY);
  translate(-camTargetX, 0, 0);

  // ライティング
  ambientLight(140, 145, 155);
  directionalLight(255, 252, 245, 0.4, 0.8, -0.5);
  directionalLight(180, 195, 220, -0.5, 0.3, 0.6);

  // 白い地面の描画
  drawGround();

  // 1. すべての瓶の更新と「中のボール」を先に描画（不透明）
  for (Jar j : jars) {
    if (!isPaused) {
      j.updateBalls();
    }
    j.drawBalls();
  }

  // 2. 瓶のガラス本体を後から描画（半透明）
  for (Jar j : jars) {
    j.drawGlass();
  }

  popMatrix();

  // 2D HUD表示
  drawHUD();
}

void drawGround() {
  pushMatrix();
  translate(camTargetX, 0, 0);
  noStroke();
  fill(252, 253, 255);
  beginShape(QUADS);
  float s = 3000;
  vertex(-s, 0, -s);
  vertex( s, 0, -s);
  vertex( s, 0,  s);
  vertex(-s, 0,  s);
  endShape();

  // 地面の薄いグリッド線（奥行き感用）
  stroke(220, 226, 235);
  strokeWeight(1);
  for (int x = -1500; x <= 1500; x += 100) {
    line(x, -0.5, -1500, x, -0.5, 1500);
  }
  for (int z = -1500; z <= 1500; z += 100) {
    line(-1500, -0.5, z, 1500, -0.5, z);
  }
  popMatrix();
}

void drawHUD() {
  camera();
  hint(DISABLE_DEPTH_TEST);
  noLights();

  Jar activeJar = jars.get(currentJarIndex);
  int totalBalls = currentJarIndex * 60 + activeJar.balls.size();

  fill(255, 255, 255, 220);
  stroke(210, 218, 230);
  strokeWeight(1);
  rect(16, 16, 235, 110, 8);
  noStroke();

  fill(40, 50, 70);
  textAlign(LEFT, TOP);
  textSize(14);
  text("3D Jar Ball Counter", 28, 26);

  textSize(12);
  fill(70, 85, 110);
  text("Jars        : " + jars.size(), 28, 52);
  text("Current Jar : " + activeJar.balls.size() + " / 60", 28, 72);
  text("Total Balls : " + totalBalls + (isPaused ? " (PAUSED)" : ""), 28, 92);

  hint(ENABLE_DEPTH_TEST);
}

void mouseDragged() {
  float sensitivity = 0.007;
  camRotY += (mouseX - pmouseX) * sensitivity;
  camRotX -= (mouseY - pmouseY) * sensitivity;
  camRotX = constrain(camRotX, -HALF_PI + 0.05, -0.05);
}

void mouseWheel(MouseEvent event) {
  camDist += event.getCount() * 30;
  camDist = constrain(camDist, 200, 1400);
}

void keyPressed() {
  if (key == ' ') {
    isPaused = !isPaused;
    if (!isPaused) {
      lastDropTime = millis();
    }
  } else if (key == 'r' || key == 'R') {
    resetSimulation();
  }
}

// 瓶クラス
class Jar {
  float x, y, z;
  int id;
  float radius = 45;
  float height = 140;
  float neckRadius = 28;
  ArrayList<Ball> balls;

  Jar(float x, float y, float z, int id) {
    this.x = x;
    this.y = y;
    this.z = z;
    this.id = id;
    this.balls = new ArrayList<Ball>();
  }

  void spawnBall() {
    float r = 11.5;
    float bx = random(-neckRadius * 0.45, neckRadius * 0.45);
    float bz = random(-neckRadius * 0.45, neckRadius * 0.45);
    float by = -height - 70; // 瓶の口の上から落下
    color c = color(
      random(70, 245),
      random(90, 235),
      random(110, 250)
    );
    balls.add(new Ball(bx, by, bz, r, c));
  }

  void updateBalls() {
    float gravity = 0.45;
    float damping = 0.45;
    float innerR = radius - 3;

    // 重力と移動
    for (Ball b : balls) {
      b.vy += gravity;
      b.x += b.vx;
      b.y += b.vy;
      b.z += b.vz;

      // 瓶の底との衝突 (y = 0 が地面、底の厚み分 -4)
      float floorY = -4 - b.r;
      if (b.y > floorY) {
        b.y = floorY;
        b.vy *= -damping;
        b.vx *= 0.85;
        b.vz *= 0.85;
      }

      // 瓶の側面（円柱内壁）との衝突
      float distXZ = sqrt(b.x * b.x + b.z * b.z);
      if (b.y > -height && distXZ + b.r > innerR) {
        float overlap = (distXZ + b.r) - innerR;
        float nx = b.x / max(distXZ, 0.001);
        float nz = b.z / max(distXZ, 0.001);
        b.x -= nx * overlap;
        b.z -= nz * overlap;
        b.vx *= -damping;
        b.vz *= -damping;
      }
    }

    // ボール同士の衝突解決（反復して安定させる）
    for (int iter = 0; iter < 3; iter++) {
      for (int i = 0; i < balls.size(); i++) {
        Ball a = balls.get(i);
        for (int j = i + 1; j < balls.size(); j++) {
          Ball b = balls.get(j);
          float dx = b.x - a.x;
          float dy = b.y - a.y;
          float dz = b.z - a.z;
          float distSq = dx * dx + dy * dy + dz * dz;
          float minDist = a.r + b.r;
          if (distSq < minDist * minDist && distSq > 0.0001) {
            float dist = sqrt(distSq);
            float overlap = (minDist - dist) * 0.5;
            float nx = dx / dist;
            float ny = dy / dist;
            float nz = dz / dist;

            a.x -= nx * overlap;
            a.y -= ny * overlap;
            a.z -= nz * overlap;
            b.x += nx * overlap;
            b.y += ny * overlap;
            b.z += nz * overlap;

            // 速度の減衰
            a.vx *= 0.92;
            a.vy *= 0.92;
            a.vz *= 0.92;
            b.vx *= 0.92;
            b.vy *= 0.92;
            b.vz *= 0.92;
          }
        }
      }
    }
  }

  void drawBalls() {
    pushMatrix();
    translate(x, y, z);
    noStroke();
    for (Ball b : balls) {
      pushMatrix();
      translate(b.x, b.y, b.z);
      fill(b.col);
      sphere(b.r);
      popMatrix();
    }
    popMatrix();
  }

  void drawGlass() {
    pushMatrix();
    translate(x, y, z);

    // 地面への柔らかい影
    noStroke();
    fill(185, 195, 210, 120);
    pushMatrix();
    translate(0, -0.8, 0);
    rotateX(HALF_PI);
    ellipse(0, 0, radius * 2.15, radius * 2.15);
    popMatrix();

    // ガラス瓶の半透明描画
    hint(DISABLE_DEPTH_MASK);
    int segs = 48;
    float bodyH = height * 0.78;

    // 1. ガラスの厚い底面（わずかに青緑がかったガラス色）
    fill(195, 225, 235, 115);
    pushMatrix();
    translate(0, -2.5, 0);
    rotateX(HALF_PI);
    ellipse(0, 0, radius * 1.98, radius * 1.98);
    popMatrix();

    // 2. 胴体（滑らかなガラス面・ワイヤーフレーム線なし）
    noStroke();
    fill(215, 238, 250, 48);
    beginShape(QUAD_STRIP);
    for (int i = 0; i <= segs; i++) {
      float a = map(i, 0, segs, 0, TWO_PI);
      float cx = cos(a) * radius;
      float cz = sin(a) * radius;
      vertex(cx, -bodyH, cz);
      vertex(cx, -2, cz);
    }
    endShape();

    // 3. 肩〜首（サインカーブで滑らかにすぼまる曲線）
    int neckSteps = 8;
    for (int s = 0; s < neckSteps; s++) {
      float t0 = (float)s / neckSteps;
      float t1 = (float)(s + 1) / neckSteps;
      float y0 = lerp(-bodyH, -height, t0);
      float y1 = lerp(-bodyH, -height, t1);
      float r0 = lerp(radius, neckRadius, 0.5 - 0.5 * cos(t0 * PI));
      float r1 = lerp(radius, neckRadius, 0.5 - 0.5 * cos(t1 * PI));

      fill(215, 238, 250, 52);
      beginShape(QUAD_STRIP);
      for (int i = 0; i <= segs; i++) {
        float a = map(i, 0, segs, 0, TWO_PI);
        vertex(cos(a) * r1, y1, sin(a) * r1);
        vertex(cos(a) * r0, y0, sin(a) * r0);
      }
      endShape();
    }

    // 4. ガラスの縦ハイライト（環境光の映り込み）
    fill(255, 255, 255, 110);
    for (int hIdx = 0; hIdx < 2; hIdx++) {
      float baseAngle = (hIdx == 0) ? -0.65 : 2.1;
      float widthAngle = (hIdx == 0) ? 0.14 : 0.07;
      beginShape(QUAD_STRIP);
      for (int s = 0; s <= 10; s++) {
        float t = (float)s / 10;
        float hy = lerp(-6, -height + 4, t);
        float hr = (hy > -bodyH) ? radius + 0.4 : lerp(radius, neckRadius, 0.5 - 0.5 * cos(((hy + bodyH) / (bodyH - height)) * PI)) + 0.4;
        vertex(cos(baseAngle - widthAngle) * hr, hy, sin(baseAngle - widthAngle) * hr);
        vertex(cos(baseAngle + widthAngle) * hr, hy, sin(baseAngle + widthAngle) * hr);
      }
      endShape();
    }

    // 5. 底の縁と口元の厚みのあるガラスリング
    noFill();
    stroke(185, 215, 235, 160);
    strokeWeight(2.5);
    pushMatrix();
    translate(0, -2, 0);
    rotateX(HALF_PI);
    ellipse(0, 0, radius * 2, radius * 2);
    popMatrix();

    stroke(230, 245, 255, 210);
    strokeWeight(3.5);
    pushMatrix();
    translate(0, -height, 0);
    rotateX(HALF_PI);
    ellipse(0, 0, neckRadius * 2, neckRadius * 2);
    popMatrix();

    hint(ENABLE_DEPTH_MASK);
    popMatrix();
  }
}

// ボールクラス
class Ball {
  float x, y, z;
  float vx = 0, vy = 0, vz = 0;
  float r;
  color col;

  Ball(float x, float y, float z, float r, color col) {
    this.x = x;
    this.y = y;
    this.z = z;
    this.r = r;
    this.col = col;
  }
}
