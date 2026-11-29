// 太陽系 3D シミュレーション (自転・公転アニメーション)
// 操作方法:
//   マウスドラッグ : 視点の回転
//   マウスホイール : ズームイン / ズームアウト
//   SPACE          : 一時停止 / 再生
//   UP / DOWN      : アニメーション速度の変更
//   O              : 軌道線の表示 / 非表示
//   L              : 惑星名の表示 / 非表示
//   R              : 視点・速度のリセット

Planet sun;
Planet[] planets;
PVector[] stars;

// カメラ制御用変数
float camRotX = -0.35;
float camRotY = 0.4;
float camDist = 950;

// アニメーション制御用変数
boolean isPaused = false;
boolean showOrbits = true;
boolean showLabels = true;
float timeScale = 1.0;

// スライダーUI用変数
float sliderX = 28;
float sliderY = 72;
float sliderW = 230;
float sliderH = 10;
boolean isDraggingSlider = false;

// タイマー機能用変数
int selectedPlanetIndex = 2; // 初期選択: Earth
float sunPulseTimer = 0;     // 1周完了時の太陽脈動タイマー

// 視点モード用変数
boolean isFirstPersonView = false;

void setup() {
  size(1200, 800, P3D);
  frameRate(60);
  smooth(4);
  sphereDetail(36);

  // 星空の生成
  stars = new PVector[700];
  for (int i = 0; i < stars.length; i++) {
    float theta = random(TWO_PI);
    float phi = acos(random(-1, 1));
    float r = random(1800, 2600);
    stars[i] = new PVector(
      r * sin(phi) * cos(theta),
      r * sin(phi) * sin(theta),
      r * cos(phi)
    );
  }

  // 太陽の生成 (中心・自転のみ)
  sun = new Planet("Sun", 55, 0, 0, 0.004, 0, 0.0,
    color(255, 190, 50), color(255, 100, 10), 0, false, false);

  // 1倍速(60fps)で地球がちょうど1分(60秒=3600フレーム)で1周する角速度
  float earthOrbitSpeed = TWO_PI / 3600.0;

  // 8惑星の生成 (名前, 半径, 公転半径, 公転速度, 自転速度, 軌道傾斜, 地軸傾斜, 基本色, 模様色, 模様タイプ, 環, 月)
  planets = new Planet[8];
  planets[0] = new Planet("Mercury",  7, 100, earthOrbitSpeed / 0.241, 0.015,  0.05, 0.03, color(165, 160, 155), color(115, 110, 105), 1, false, false);
  planets[1] = new Planet("Venus",   11, 145, earthOrbitSpeed / 0.615, -0.008, 0.03, 0.05, color(230, 190, 130), color(195, 150,  90), 2, false, false);
  planets[2] = new Planet("Earth",   13, 200, earthOrbitSpeed,         0.045,  0.00, 0.41, color( 45, 120, 215), color( 60, 165,  85), 3, false, true);
  planets[3] = new Planet("Mars",    10, 255, earthOrbitSpeed / 1.881, 0.042,  0.03, 0.44, color(210,  95,  60), color(155,  60,  35), 1, false, false);
  planets[4] = new Planet("Jupiter", 30, 345, earthOrbitSpeed / 11.86, 0.085,  0.02, 0.05, color(215, 175, 135), color(175, 115,  80), 2, false, false);
  planets[5] = new Planet("Saturn",  25, 445, earthOrbitSpeed / 29.46, 0.075,  0.04, 0.47, color(225, 200, 145), color(190, 165, 115), 2, true,  false);
  planets[6] = new Planet("Uranus",  18, 535, earthOrbitSpeed / 84.01, -0.055, 0.01, 1.71, color(135, 215, 225), color( 95, 175, 190), 2, false, false);
  planets[7] = new Planet("Neptune", 17, 615, earthOrbitSpeed / 164.8, 0.058,  0.03, 0.49, color( 65, 105, 225), color( 40,  70, 175), 2, false, false);
}

void draw() {
  background(5, 7, 16);

  // 3Dカメラの設定
  pushMatrix();
  if (isFirstPersonView) {
    Planet target = planets[selectedPlanetIndex];
    float px = cos(target.orbitAngle) * target.orbitRadius;
    float pz = sin(target.orbitAngle) * target.orbitRadius;
    float py = -pz * sin(target.orbitTilt);
    float pzTilted = pz * cos(target.orbitTilt);

    // 惑星の少し上空・外側にカメラを配置
    float eyeX = px;
    float eyeY = py - target.radius - 10;
    float eyeZ = pzTilted;

    // 太陽方向を基準に、マウスドラッグ(camRotX, camRotY)で周囲を見渡す
    float baseYaw = atan2(-eyeZ, -eyeX);
    float yaw = baseYaw + camRotY;
    float pitch = constrain(camRotX, -HALF_PI + 0.1, HALF_PI - 0.1);
    float lookX = eyeX + cos(pitch) * cos(yaw) * 200;
    float lookY = eyeY - sin(pitch) * 200;
    float lookZ = eyeZ + cos(pitch) * sin(yaw) * 200;

    camera(eyeX, eyeY, eyeZ, lookX, lookY, lookZ, 0, 1, 0);
  } else {
    translate(width / 2.0, height / 2.0, 0);
    translate(0, 0, -camDist + 500);
    rotateX(camRotX);
    rotateY(camRotY);
  }

  // 背景の星空を描画
  drawStars();

  // 光源の設定 (太陽の位置から全方向へ)
  ambientLight(45, 48, 65);
  pointLight(255, 245, 220, 0, 0, 0);

  // 太陽の描画と自転
  if (!isPaused) {
    sun.update(timeScale);
  }
  drawSun();

  // 各惑星の更新と描画
  for (int i = 0; i < planets.length; i++) {
    Planet p = planets[i];
    if (!isPaused) {
      boolean completedOrbit = p.update(timeScale);
      if (completedOrbit && i == selectedPlanetIndex) {
        sunPulseTimer = 180; // 約3秒間、太陽を脈動させる
      }
    }
    if (showOrbits) {
      p.drawOrbit();
    }
    p.draw();
  }

  popMatrix();

  // 2D UIオーバーレイの描画
  drawHUD();
}

void drawStars() {
  stroke(220, 230, 255, 180);
  strokeWeight(1.5);
  beginShape(POINTS);
  for (PVector s : stars) {
    vertex(s.x, s.y, s.z);
  }
  endShape();
  strokeWeight(1);
}

void drawSun() {
  pushMatrix();
  rotateY(sun.rotationAngle);

  // タイマー完了時の脈動アニメーション
  if (sunPulseTimer > 0) {
    float pulseScale = 1.0 + 0.25 * sin(sunPulseTimer * 0.28);
    scale(pulseScale);
    sunPulseTimer--;
  }

  // 太陽本体を陰影なしで明るく発光させる
  noLights();
  emissive(255, 235, 160);
  shape(sun.globe);
  emissive(0, 0, 0);

  // 加算合成で多層のコロナ・グローを描画
  blendMode(ADD);
  hint(DISABLE_DEPTH_MASK);
  noStroke();
  fill(255, 240, 170, 95);
  sphere(sun.radius * 1.08);
  fill(255, 195, 70, 65);
  sphere(sun.radius * 1.20);
  fill(255, 140, 30, 35);
  sphere(sun.radius * 1.38);
  fill(255, 100, 10, 18);
  sphere(sun.radius * 1.62);
  hint(ENABLE_DEPTH_MASK);
  blendMode(BLEND);

  // 惑星用の光源を再設定
  ambientLight(45, 48, 65);
  pointLight(255, 245, 220, 0, 0, 0);
  popMatrix();

  if (showLabels) {
    drawLabel3D("Sun", 0, -sun.radius - 22, 0);
  }
}

void drawLabel3D(String textStr, float x, float y, float z) {
  float sx = screenX(x, y, z);
  float sy = screenY(x, y, z);
  float sz = screenZ(x, y, z);
  if (sz < 1.0) {
    pushMatrix();
    camera();
    hint(DISABLE_DEPTH_TEST);
    fill(230, 240, 255, 210);
    textAlign(CENTER, BOTTOM);
    textSize(12);
    text(textStr, sx, sy);
    hint(ENABLE_DEPTH_TEST);
    popMatrix();
  }
}

void drawHUD() {
  camera();
  hint(DISABLE_DEPTH_TEST);
  noLights();

  fill(10, 14, 28, 175);
  noStroke();
  rect(16, 16, 265, 282, 8);

  fill(235, 240, 255);
  textAlign(LEFT, TOP);
  textSize(14);
  text("Astronaunt Clock", 28, 26);

  textSize(11);
  fill(185, 195, 220);
  String status = isPaused ? "PAUSED" : String.format("Speed: %.1fx", timeScale);
  text("Status : " + status, 28, 50);

  // timeScale スライダーバーの描画
  fill(50, 60, 85);
  rect(sliderX, sliderY, sliderW, sliderH, 5);

  float normVal = constrain(map(timeScale, 0.0, 5.0, 0.0, 1.0), 0.0, 1.0);
  fill(255, 190, 70);
  rect(sliderX, sliderY, sliderW * normVal, sliderH, 5);

  float knobX = sliderX + sliderW * normVal;
  fill(245, 248, 255);
  stroke(255, 190, 70);
  strokeWeight(1.5);
  ellipse(knobX, sliderY + sliderH / 2.0, 16, 16);
  noStroke();

  // 公転周期一覧 (1x: Earth = 1m)
  fill(220, 230, 250);
  text("Orbit Period (at 1.0x)", 28, 96);

  String[][] periodTable = {
    {"Mercury", "14.5s"},
    {"Venus",   "36.9s"},
    {"Earth",   "1m 00s"},
    {"Mars",    "1m 53s"},
    {"Jupiter", "11m 52s"},
    {"Saturn",  "29m 28s"},
    {"Uranus",  "1h 24m"},
    {"Neptune", "2h 45m"}
  };

  float rowY = 116;
  for (int i = 0; i < periodTable.length; i++) {
    boolean isSelected = (i == selectedPlanetIndex);
    if (isSelected) {
      fill(255, 190, 70, 45);
      noStroke();
      rect(24, rowY - 2, 238, 16, 4);
      fill(255, 220, 120);
      text("▶ " + periodTable[i][0], 28, rowY);
    } else {
      fill(185, 195, 220);
      text("   " + periodTable[i][0], 28, rowY);
    }
    text(periodTable[i][1], 135, rowY);
    rowY += 17;
  }

  // 視点切り替えボタン
  fill(isFirstPersonView ? color(70, 140, 220, 180) : color(50, 60, 85, 200));
  stroke(130, 180, 240, 150);
  strokeWeight(1);
  rect(28, 258, 230, 26, 5);
  noStroke();
  fill(240, 245, 255);
  textAlign(CENTER, CENTER);
  String viewLabel = isFirstPersonView
    ? "View: " + planets[selectedPlanetIndex].name + " POV (V)"
    : "View: Overview (V)";
  text(viewLabel, 28 + 115, 258 + 13);
  textAlign(LEFT, TOP);

  hint(ENABLE_DEPTH_TEST);
}

void updateSliderFromMouse() {
  float normVal = constrain((mouseX - sliderX) / sliderW, 0.0, 1.0);
  timeScale = normVal * 5.0;
}

void mousePressed() {
  if (mouseX >= sliderX - 10 && mouseX <= sliderX + sliderW + 10 &&
      mouseY >= sliderY - 12 && mouseY <= sliderY + sliderH + 12) {
    isDraggingSlider = true;
    updateSliderFromMouse();
    return;
  }

  // 公転周期表の惑星クリック判定
  if (mouseX >= 24 && mouseX <= 262 && mouseY >= 114 && mouseY <= 114 + 8 * 17) {
    int idx = (int)((mouseY - 114) / 17);
    if (idx >= 0 && idx < planets.length) {
      selectedPlanetIndex = idx;
    }
    return;
  }

  // 視点切り替えボタンのクリック判定
  if (mouseX >= 28 && mouseX <= 258 && mouseY >= 258 && mouseY <= 284) {
    isFirstPersonView = !isFirstPersonView;
    if (isFirstPersonView) {
      camRotX = 0.0;
      camRotY = 0.0;
    } else {
      camRotX = -0.35;
      camRotY = 0.4;
    }
  }
}

void mouseDragged() {
  if (isDraggingSlider) {
    updateSliderFromMouse();
    return;
  }
  float sensitivity = 0.007;
  camRotY += (mouseX - pmouseX) * sensitivity;
  camRotX -= (mouseY - pmouseY) * sensitivity;
  camRotX = constrain(camRotX, -HALF_PI + 0.05, HALF_PI - 0.05);
}

void mouseReleased() {
  isDraggingSlider = false;
}

void mouseWheel(MouseEvent event) {
  float e = event.getCount();
  camDist += e * 35;
  camDist = constrain(camDist, 250, 2200);
}

void keyPressed() {
  if (key == ' ') {
    isPaused = !isPaused;
  } else if (keyCode == UP) {
    timeScale = min(timeScale + 0.2, 5.0);
  } else if (keyCode == DOWN) {
    timeScale = max(timeScale - 0.2, 0.2);
  } else if (key == 'o' || key == 'O') {
    showOrbits = !showOrbits;
  } else if (key == 'l' || key == 'L') {
    showLabels = !showLabels;
  } else if (key == 'v' || key == 'V') {
    isFirstPersonView = !isFirstPersonView;
    if (isFirstPersonView) {
      camRotX = 0.0;
      camRotY = 0.0;
    } else {
      camRotX = -0.35;
      camRotY = 0.4;
    }
  } else if (key == 'r' || key == 'R') {
    camRotX = -0.35;
    camRotY = 0.4;
    camDist = 950;
    timeScale = 1.0;
    isPaused = false;
  }
}

// 惑星クラス
class Planet {
  String name;
  float radius;
  float orbitRadius;
  float orbitSpeed;
  float rotationSpeed;
  float orbitTilt;
  float axialTilt;
  float orbitAngle;
  float rotationAngle;
  boolean hasRing;
  boolean hasMoon;
  float moonAngle = 0;
  PShape globe;

  Planet(String name, float radius, float orbitRadius, float orbitSpeed,
         float rotationSpeed, float orbitTilt, float axialTilt,
         color baseCol, color accentCol, int texType,
         boolean hasRing, boolean hasMoon) {
    this.name = name;
    this.radius = radius;
    this.orbitRadius = orbitRadius;
    this.orbitSpeed = orbitSpeed;
    this.rotationSpeed = rotationSpeed;
    this.orbitTilt = orbitTilt;
    this.axialTilt = axialTilt;
    this.hasRing = hasRing;
    this.hasMoon = hasMoon;
    this.orbitAngle = random(TWO_PI);
    this.rotationAngle = random(TWO_PI);

    PImage tex = createPlanetTexture(baseCol, accentCol, texType);
    noStroke();
    this.globe = createShape(SPHERE, radius);
    this.globe.setTexture(tex);
  }

  boolean update(float scale) {
    orbitAngle += orbitSpeed * scale;
    boolean completed = false;
    if (orbitAngle >= TWO_PI) {
      orbitAngle -= TWO_PI;
      completed = true;
    }
    rotationAngle += rotationSpeed * scale;
    if (hasMoon) {
      moonAngle += 0.06 * scale;
    }
    return completed;
  }

  void drawOrbit() {
    pushMatrix();
    rotateX(orbitTilt);
    noFill();
    stroke(120, 140, 180, 65);
    strokeWeight(1);
    beginShape();
    int steps = 90;
    for (int i = 0; i <= steps; i++) {
      float a = map(i, 0, steps, 0, TWO_PI);
      vertex(cos(a) * orbitRadius, 0, sin(a) * orbitRadius);
    }
    endShape();

    // 地球の軌道（1倍速で1分＝60秒）に時計の秒針のような薄い目盛りを刻む
    if (name.equals("Earth")) {
      for (int s = 0; s < 60; s++) {
        float a = map(s, 0, 60, 0, TWO_PI);
        boolean isMajor = (s % 5 == 0);
        float len = isMajor ? 10 : 5;
        stroke(180, 210, 255, isMajor ? 90 : 40);
        strokeWeight(isMajor ? 1.5 : 1);
        float rIn = orbitRadius - len;
        float rOut = orbitRadius + len;
        line(cos(a) * rIn, 0, sin(a) * rIn,
             cos(a) * rOut, 0, sin(a) * rOut);
      }

      // 基準点（0秒位置: 角度0）に印をつける
      stroke(255, 220, 100, 220);
      strokeWeight(2.5);
      line(orbitRadius - 18, 0, 0, orbitRadius + 18, 0, 0);
      pushMatrix();
      translate(orbitRadius, 0, 0);
      noStroke();
      fill(255, 220, 100, 230);
      sphere(4.0);
      popMatrix();
      if (showLabels) {
        drawLabel3D("0s", orbitRadius + 24, -8, 0);
      }
    }

    popMatrix();
  }

  void draw() {
    pushMatrix();
    rotateX(orbitTilt);

    // 公転位置へ移動
    float px = cos(orbitAngle) * orbitRadius;
    float pz = sin(orbitAngle) * orbitRadius;
    translate(px, 0, pz);

    // 惑星名ラベル
    if (showLabels) {
      drawLabel3D(name, 0, -radius - 14, 0);
    }

    // 地軸の傾きと自転
    pushMatrix();
    rotateZ(axialTilt);
    rotateY(rotationAngle);
    shape(globe);
    popMatrix();

    // 土星の環
    if (hasRing) {
      pushMatrix();
      rotateZ(axialTilt);
      rotateX(HALF_PI);
      noFill();
      for (float r = radius * 1.35; r <= radius * 2.15; r += 2.0) {
        float alpha = map(r, radius * 1.35, radius * 2.15, 160, 60);
        stroke(215, 195, 155, alpha);
        strokeWeight(1.5);
        ellipse(0, 0, r * 2, r * 2);
      }
      popMatrix();
    }

    // 地球の月
    if (hasMoon) {
      pushMatrix();
      rotateY(moonAngle);
      translate(radius * 2.2, 0, 0);
      noStroke();
      fill(200, 200, 205);
      sphere(3.5);
      popMatrix();
    }

    popMatrix();
  }

  // 自転が視認しやすいプロシージャルテクスチャを生成
  PImage createPlanetTexture(color c1, color c2, int type) {
    int w = 128;
    int h = 64;
    PGraphics pg = createGraphics(w, h);
    pg.beginDraw();
    pg.background(c1);
    pg.noStroke();

    if (type == 0) {
      // 太陽: 粒状斑風の模様
      for (int i = 0; i < 120; i++) {
        pg.fill(c2, 120);
        pg.ellipse(random(w), random(h), random(6, 18), random(6, 18));
      }
    } else if (type == 1) {
      // 岩石惑星: クレーター風の斑点
      for (int i = 0; i < 45; i++) {
        pg.fill(c2, 140);
        pg.ellipse(random(w), random(h), random(4, 14), random(4, 12));
      }
    } else if (type == 2) {
      // ガス惑星: 緯度方向の縞模様
      for (int y = 0; y < h; y += 6) {
        pg.fill(c2, random(70, 160));
        pg.rect(0, y, w, random(2, 5));
      }
      pg.fill(c2, 190);
      pg.ellipse(w * 0.35, h * 0.6, 16, 10);
    } else if (type == 3) {
      // 地球: 大陸と雲・極冠
      pg.fill(c2);
      for (int i = 0; i < 18; i++) {
        pg.ellipse(random(w), random(12, h - 12), random(10, 28), random(8, 20));
      }
      pg.fill(255, 255, 255, 180);
      pg.rect(0, 0, w, 6);
      pg.rect(0, h - 6, w, 6);
    }

    pg.endDraw();
    return pg.get();
  }
}
