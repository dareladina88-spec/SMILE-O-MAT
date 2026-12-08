import gab.opencv.*;
import processing.video.*;
import java.awt.*;

Capture video;
OpenCV opencvWajah;
OpenCV opencvMulut;
OpenCV opencvMata;

int screenState = 0;

String currentExpression = "NEUTRAL";
String lockedExpression = "NEUTRAL";
int holdTimer = 0;

boolean faceDetected = false;
Rectangle[] faces = new Rectangle[0];
boolean kameraSiap = false;
volatile boolean adaFrameBaru = false;
int skipDeteksi = 0;
boolean sedangCapture = false;
String ekspresiUntukUpload = "";

void setup() {
  size(1280, 800, P3D);
  pixelDensity(1);
  frameRate(60);
  surface.setTitle("Smile-O-Mat - Multi-Expression Detector");
}

void siapkanKamera() {
  if (!kameraSiap) {
    video = new Capture(this, 320, 240);
    
    opencvWajah = new OpenCV(this, 320, 240);
    opencvWajah.loadCascade(OpenCV.CASCADE_FRONTALFACE);  
    
    opencvMulut = new OpenCV(this, 320, 240);
    opencvMulut.loadCascade(OpenCV.CASCADE_MOUTH); 
    
    opencvMata = new OpenCV(this, 320, 240);
    opencvMata.loadCascade(OpenCV.CASCADE_EYE);
    
    video.start();
    kameraSiap = true;
  }
}

void captureEvent(Capture c) {
  c.read();
  adaFrameBaru = true;
}

void draw() {
  if (screenState == 0) {
    gambarLayarPembuka();
  } else if (screenState == 1) {
    gambarLayarPilihMode();
  } else {
    if (!kameraSiap) {
      siapkanKamera();
    }
    
    if (adaFrameBaru) {
      adaFrameBaru = false;
      skipDeteksi++;
      if (skipDeteksi >= 2) {
        skipDeteksi = 0;
        prosesDeteksiEkspresi();
      }
    }
    
    if (screenState == 2) {
      gambarMode2D();
    } else if (screenState == 3) {
      gambarMode3D();
    }
    
    if (sedangCapture) {
      saveFrame("smilie_capture.png");
      sedangCapture = false;
      mulaiUploadKeMastodon(ekspresiUntukUpload);
    }
  }
}

void gambarLayarPembuka() {
  hint(DISABLE_DEPTH_TEST);
  background(24, 30, 44);
  
  noStroke();
  fill(255, 215, 50, 18);
  ellipse(width / 2, height / 2, 680, 680);
  ellipse(width / 2, height / 2, 470, 470);
  
  fill(255, 215, 50);
  ellipse(width / 2, height / 2 - 175, 92, 92);
  fill(35);
  ellipse(width / 2 - 17, height / 2 - 185, 12, 15);
  ellipse(width / 2 + 17, height / 2 - 185, 12, 15);
  noFill();
  stroke(35);
  strokeWeight(5);
  arc(width / 2, height / 2 - 168, 46, 34, 0.2, PI - 0.2);
  noStroke();
  
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(64);
  text("SMILE-O-MAT", width / 2, height / 2 - 65);
  
  fill(175, 195, 220);
  textSize(22);
  text("Multi-Expression Face Detector", width / 2, height / 2 - 5);
  
  float btnX = width / 2;
  float btnY = height / 2 + 105;
  boolean hover = abs(mouseX - btnX) < 140 && abs(mouseY - btnY) < 38;
  
  rectMode(CENTER);
  fill(hover ? color(0, 210, 145) : color(0, 175, 120));
  rect(btnX, btnY, 280, 76, 18);
  
  fill(255);
  textSize(30);
  text("OPEN", btnX, btnY - 2);
}

void gambarLayarPilihMode() {
  hint(DISABLE_DEPTH_TEST);
  background(28, 34, 48);
  
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(44);
  text("PILIH MODE TAMPILAN", width / 2, 145);
  
  fill(175, 195, 220);
  textSize(20);
  text("Pilih avatar yang ingin digunakan:", width / 2, 200);
  
  rectMode(CENTER);
  
  // Kartu Mode 2D
  float card2DX = width / 2 - 220;
  float cardY = height / 2 + 35;
  boolean hover2D = abs(mouseX - card2DX) < 170 && abs(mouseY - cardY) < 155;
  
  stroke(hover2D ? color(0, 220, 155) : color(70, 85, 110));
  strokeWeight(hover2D ? 3 : 1.5);
  fill(hover2D ? color(42, 54, 74) : color(36, 44, 60));
  rect(card2DX, cardY, 340, 310, 20);
  noStroke();
  
  fill(255, 235, 40);
  ellipse(card2DX, cardY - 60, 76, 86);
  fill(20);
  ellipse(card2DX - 14, cardY - 70, 10, 14);
  ellipse(card2DX + 14, cardY - 70, 10, 14);
  fill(255, 165, 0);
  ellipse(card2DX, cardY - 58, 9, 8);
  fill(235, 45, 45);
  ellipse(card2DX, cardY - 40, 30, 12);
  
  fill(255);
  textSize(28);
  text("AVATAR 2D", card2DX, cardY + 30);
  fill(170, 190, 215);
  textSize(15);
  text("Karakter Emoji Sesuai Ekspresi", card2DX, cardY + 82);
  
  // Kartu Mode 3D (Stickman 3D)
  float card3DX = width / 2 + 220;
  boolean hover3D = abs(mouseX - card3DX) < 170 && abs(mouseY - cardY) < 155;
  
  stroke(hover3D ? color(80, 175, 255) : color(70, 85, 110));
  strokeWeight(hover3D ? 3 : 1.5);
  fill(hover3D ? color(42, 54, 74) : color(36, 44, 60));
  rect(card3DX, cardY, 340, 310, 20);
  noStroke();
  
  fill(255, 220, 60);
  ellipse(card3DX, cardY - 82, 42, 42);
  stroke(230, 240, 255);
  strokeWeight(5);
  line(card3DX, cardY - 61, card3DX, cardY - 24);
  line(card3DX - 24, cardY - 48, card3DX + 24, cardY - 48);
  line(card3DX, cardY - 24, card3DX - 16, cardY - 2);
  line(card3DX, cardY - 24, card3DX + 16, cardY - 2);
  noStroke();
  
  fill(255);
  textSize(28);
  text("STICKMAN 3D", card3DX, cardY + 30);
  fill(170, 190, 215);
  textSize(15);
  text("Karakter 3D dengan ekspresi wajah real-time", card3DX, cardY + 82);
  
  gambarTombolKembali("< Awal");
}

// Sensor Muka
void prosesDeteksiEkspresi() {
  if (!kameraSiap) {
    return;
  }
  
  opencvWajah.loadImage(video);
  faces = opencvWajah.detect();
  faceDetected = (faces.length > 0);
  
  String detectedNow = "NEUTRAL";
  
  if (faceDetected) {
    Rectangle f = faces[0];
    
    int safeX = constrain(f.x, 0, 319);
    int safeW = constrain(f.width, 1, 320 - safeX);
    
    int mouthY = constrain(f.y + (int)(f.height * 0.58), 0, 239);
    int mouthH = constrain((int)(f.height * 0.42), 1, 240 - mouthY);
    
    opencvMulut.loadImage(video);
    opencvMulut.setROI(safeX, mouthY, safeW, mouthH);
    Rectangle[] mouths = opencvMulut.detect();
    
    int eyeY = constrain(f.y + (int)(f.height * 0.15), 0, 239);
    int eyeH = constrain((int)(f.height * 0.40), 1, 240 - eyeY);
    
    opencvMata.loadImage(video);
    opencvMata.setROI(safeX, eyeY, safeW, eyeH);
    Rectangle[] eyes = opencvMata.detect();
    
    if (mouths.length > 0) {
      Rectangle m = mouths[0];
      float mouthWidthRatio = (float)m.width / f.width;
      float mouthAspectRatio = (float)m.height / m.width;
      
      if (mouthAspectRatio > 0.68 && mouthWidthRatio > 0.35) {
        detectedNow = "SURPRISED";
      } else if (mouthWidthRatio > 0.41) {
        detectedNow = "SMILE";
      } else if (mouthWidthRatio < 0.31) {
        detectedNow = "SAD";
      }
    }
    
    if (detectedNow.equals("NEUTRAL") && eyes.length == 0) {
      detectedNow = "ANGRY";
    }
  }
  
  if (!faceDetected) {
    lockedExpression = "NONE";
    holdTimer = 0;
  } else {
    if (!detectedNow.equals("NEUTRAL")) {
      lockedExpression = detectedNow;
      holdTimer = 10; 
    } else {
      if (holdTimer > 0) {
        holdTimer--;
      } else {
        lockedExpression = "NEUTRAL";
      }
    }
  }
}

// Mode 2D
void gambarMode2D() {
  color bgColor = color(215);
  color statusColor = color(80);
  String statusText = "STATUS: Mencari Wajah...";
  
  if (lockedExpression.equals("SMILE")) {
    bgColor = color(195, 255, 195);
    statusColor = color(0, 140, 0);
    statusText = "EKSPRESI: SMILE! (Senang) :D";
  } else if (lockedExpression.equals("SURPRISED")) {
    bgColor = color(255, 245, 175); 
    statusColor = color(180, 130, 0);
    statusText = "EKSPRESI: SURPRISED! (Kaget) :O";
  } else if (lockedExpression.equals("ANGRY")) {
    bgColor = color(255, 190, 190);
    statusColor = color(190, 0, 0);
    statusText = "EKSPRESI: ANGRY! (Marah) >:(";
  } else if (lockedExpression.equals("SAD")) {
    bgColor = color(190, 220, 255);
    statusColor = color(0, 70, 180);
    statusText = "EKSPRESI: SAD (Sedih) :(";
  } else if (lockedExpression.equals("NEUTRAL")) {
    bgColor = color(215);
    statusColor = color(60);
    statusText = "EKSPRESI: NEUTRAL (Coba Senyum / Marah / Kaget!)";
  }
  
  background(bgColor);
  
  if (!sedangCapture) {
    pushMatrix();
    hint(DISABLE_DEPTH_TEST);
    if (kameraSiap) {
      image(video, 24, 78, 240, 180);
    }
    
    noFill();
    stroke(0, 255, 0);
    strokeWeight(2);
    for (int i = 0; i < faces.length; i++) {
      rectMode(CORNER);
      rect(24 + faces[i].x * 0.75, 78 + faces[i].y * 0.75, faces[i].width * 0.75, faces[i].height * 0.75);
    }
    
    fill(0);
    textAlign(CENTER, CENTER);
    textSize(34);
    text("SMILE-O-MAT 2D", width / 2, 55);
    
    textSize(26);
    fill(statusColor);
    text(statusText, width / 2, height - 60);
    
    gambarTombolKembali("< Pilih Mode");
    gambarTombolShare();
    gambarStatusUpload(color(30));
    hint(ENABLE_DEPTH_TEST);
    popMatrix();
  }
  
  lights();
  translate(width / 2, height / 2, 0);
  noStroke();
  float unit = 135;
  
  // Kepala
  pushMatrix();
  if (lockedExpression.equals("ANGRY")) {
    fill(255, 160, 60);
  } else {
    fill(255, 255, 0);
  }
  scale(3.0 * unit, 3.4 * unit, 1.5 * unit);
  sphere(0.5);
  popMatrix();
  
  float eyeScale = lockedExpression.equals("SURPRISED") ? 1.35 : (lockedExpression.equals("SAD") ? 0.85 : 1.0);
  float browY = -0.30;
  float browAngle = 0;
  
  if (lockedExpression.equals("SMILE")) {
    browY = -0.34;
    browAngle = -0.08;
  } else if (lockedExpression.equals("SURPRISED")) {
    browY = -0.37;
    browAngle = 0;
  } else if (lockedExpression.equals("ANGRY")) {
    browY = -0.25;
    browAngle = 0.35; 
  } else if (lockedExpression.equals("SAD")) {
    browY = -0.31;
    browAngle = -0.28; 
  }
  
  // Mata Kiri & Kanan
  pushMatrix();
  translate(-0.22 * 3 * unit, -0.13 * 3.4 * unit, 0.70 * 1.5 * unit);
  fill(0);
  scale(0.15 * 3 * unit * eyeScale, 0.19 * 3.4 * unit * eyeScale, 0.08 * 1.5 * unit);
  sphere(0.5);
  popMatrix();
  
  pushMatrix();
  translate(0.22 * 3 * unit, -0.13 * 3.4 * unit, 0.70 * 1.5 * unit);
  fill(0);
  scale(0.15 * 3 * unit * eyeScale, 0.19 * 3.4 * unit * eyeScale, 0.08 * 1.5 * unit);
  sphere(0.5);
  popMatrix();
  
  // Alis Kiri & Kanan
  pushMatrix();
  translate(-0.22 * 3 * unit, browY * 3.4 * unit, 0.70 * 1.5 * unit);
  rotateZ(browAngle);
  fill(0);
  box(0.30 * 3 * unit, 0.045 * 3.4 * unit, 0.04 * 1.5 * unit);
  popMatrix();
  
  pushMatrix();
  translate(0.22 * 3 * unit, browY * 3.4 * unit, 0.70 * 1.5 * unit);
  rotateZ(-browAngle);
  fill(0);
  box(0.30 * 3 * unit, 0.045 * 3.4 * unit, 0.04 * 1.5 * unit);
  popMatrix();
  
  // Hidung
  pushMatrix();
  translate(0, 0.02 * 3.4 * unit, 0.70 * 1.5 * unit);
  fill(255, 165, 0);
  scale(0.12 * 3 * unit, 0.10 * 3.4 * unit, 0.08 * 1.5 * unit);
  sphere(0.5);
  popMatrix();
  
  // Mulut
  float mouthW = 0.25;
  float mouthH = 0.06;
  if (lockedExpression.equals("SMILE")) {
    mouthW = 0.48;
    mouthH = 0.14;
  } else if (lockedExpression.equals("SURPRISED")) {
    mouthW = 0.26;
    mouthH = 0.26; 
  } else if (lockedExpression.equals("ANGRY")) {
    mouthW = 0.28;
    mouthH = 0.04; 
  } else if (lockedExpression.equals("SAD")) {
    mouthW = 0.20;
    mouthH = 0.07; 
  }
  
  pushMatrix();
  translate(0, 0.22 * 3.4 * unit, 0.70 * 1.5 * unit);
  fill(255, 0, 0);
  scale(mouthW * 3 * unit, mouthH * 3.4 * unit, 0.06 * 1.5 * unit);
  sphere(0.5);
  popMatrix();
  noLights();
}

// MODE 3D   
void gambarMode3D() {
  color bgColor = color(28, 34, 48);
  color statusColor = color(200, 215, 240);
  String statusText = "STICKMAN 3D: Mencari Wajah...";
  
  if (lockedExpression.equals("SMILE")) {
    bgColor = color(22, 48, 38);
    statusColor = color(85, 245, 145);
    statusText = "STICKMAN 3D: SMILE! (Senang) :D";
  } else if (lockedExpression.equals("SURPRISED")) {
    bgColor = color(50, 44, 24); 
    statusColor = color(255, 225, 85);
    statusText = "STICKMAN 3D: SURPRISED! (Kaget) :O";
  } else if (lockedExpression.equals("ANGRY")) {
    bgColor = color(52, 22, 24);
    statusColor = color(255, 100, 100);
    statusText = "STICKMAN 3D: ANGRY! (Marah) >:(";
  } else if (lockedExpression.equals("SAD")) {
    bgColor = color(22, 34, 58);
    statusColor = color(105, 185, 255);
    statusText = "STICKMAN 3D: SAD (Sedih) :(";
  } else if (lockedExpression.equals("NEUTRAL")) {
    bgColor = color(28, 34, 48);
    statusColor = color(200, 215, 240);
    statusText = "STICKMAN 3D: NEUTRAL (Senyum / Sedih / Marah / Kaget!)";
  }
  
  background(bgColor);
  
  if (!sedangCapture) {
    pushMatrix();
    hint(DISABLE_DEPTH_TEST);
    if (kameraSiap) {
      image(video, 24, 78, 240, 180);
    }
    
    noFill();
    stroke(0, 255, 0);
    strokeWeight(2);
    rectMode(CORNER);
    for (int i = 0; i < faces.length; i++) {
      rect(24 + faces[i].x * 0.75, 78 + faces[i].y * 0.75, faces[i].width * 0.75, faces[i].height * 0.75);
    }
    
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(34);
    text("SMILE-O-MAT 3D - STICKMAN", width / 2, 55);
    
    textSize(24);
    fill(statusColor);
    text(statusText, width / 2, height - 60);
    
    gambarTombolKembali("< Pilih Mode");
    gambarTombolShare();
    gambarStatusUpload(color(255, 230, 120));
    hint(ENABLE_DEPTH_TEST);
    popMatrix();
  }
  
  ambientLight(115, 120, 135);
  directionalLight(255, 250, 240, -0.35, 0.65, -1);
  float leftArmAngle = 0.45;
  float rightArmAngle = -0.45;
  float leftForearmAngle = 0.2;
  float rightForearmAngle = -0.2;
  
  pushMatrix();
  translate(width / 2, height / 2 + 20, 0);
  scale(1.3);
  noStroke();
  
  // Bayangan lantai
  pushMatrix();
  translate(0, 185, 0);
  rotateX(HALF_PI);
  fill(0, 0, 0, 65);
  ellipse(0, 0, 140, 140);
  popMatrix();
  
  // Tubuh 3D 
  fill(235, 240, 250);
  pushMatrix();
  translate(0, 35, 0);
  gambarSegmen3D(0, -45, 0, 0, 55, 0, 11);
  popMatrix();
  
  // Sendi Bahu & Pinggul
  fill(90, 165, 255);
  pushMatrix();
  translate(0, -10, 0);
  sphere(14);
  popMatrix();
  
  pushMatrix();
  translate(0, 90, 0);
  sphere(13);
  popMatrix();
  
  // Lengan Kiri 3D
  pushMatrix();
  translate(-12, -10, 0);
  rotateZ(leftArmAngle);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 58, 0, 8);
  translate(0, 58, 0);
  fill(90, 165, 255);
  sphere(9);
  rotateZ(leftForearmAngle);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 52, 0, 7.5);
  translate(0, 52, 0);
  fill(255, 225, 65);
  sphere(11);
  popMatrix();
  
  // Lengan Kanan 3D 
  pushMatrix();
  translate(12, -10, 0);
  rotateZ(rightArmAngle);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 58, 0, 8);
  translate(0, 58, 0);
  fill(90, 165, 255);
  sphere(9);
  rotateZ(rightForearmAngle);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 52, 0, 7.5);
  translate(0, 52, 0);
  fill(255, 225, 65);
  sphere(11);
  popMatrix();
  
  // Kepala 3D 
  pushMatrix();
  translate(0, -78, 0);
  if (lockedExpression.equals("ANGRY")) {
    fill(255, 145, 65);
  } else {
    fill(255, 235, 45);
  }
  sphere(58);
  gambarWajahStickman3D(lockedExpression);
  popMatrix();
  
  // Kaki Kiri & Kanan 3D 
  float legSpread = 0.16;
  
  // Kaki Kiri
  pushMatrix();
  translate(-10, 90, 0);
  rotateZ(legSpread);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 52, 0, 8.5);
  translate(0, 52, 0);
  fill(90, 165, 255);
  sphere(9);
  rotateZ(-legSpread * 0.7);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 50, 0, 8);
  translate(0, 50, 8);
  fill(70, 85, 110);
  box(22, 12, 34);
  popMatrix();
  
  // Kaki Kanan
  pushMatrix();
  translate(10, 90, 0);
  rotateZ(-legSpread);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 52, 0, 8.5);
  translate(0, 52, 0);
  fill(90, 165, 255);
  sphere(9);
  rotateZ(legSpread * 0.7);
  fill(235, 240, 250);
  gambarSegmen3D(0, 0, 0, 0, 50, 0, 8);
  translate(0, 50, 8);
  fill(70, 85, 110);
  box(22, 12, 34);
  popMatrix();
  
  popMatrix(); 
  noLights();
}

// 3D Model Sensor
void gambarWajahStickman3D(String ekspresi) {
  float eyeScale = ekspresi.equals("SURPRISED") ? 1.35 : (ekspresi.equals("SAD") ? 0.85 : 1.0);
  float browY = -16;
  float browAngle = 0;
  
  if (ekspresi.equals("SMILE")) {
    browY = -20;
    browAngle = -0.10;
  } else if (ekspresi.equals("SURPRISED")) {
    browY = -23;
    browAngle = 0;
  } else if (ekspresi.equals("ANGRY")) {
    browY = -13;
    browAngle = 0.38;
  } else if (ekspresi.equals("SAD")) {
    browY = -17;
    browAngle = -0.30;
  }
  
  fill(15);
  pushMatrix();
  translate(-19, -6, 52);
  scale(1.0 * eyeScale, 1.25 * eyeScale, 0.5);
  sphere(7);
  popMatrix();
  
  pushMatrix();
  translate(19, -6, 52);
  scale(1.0 * eyeScale, 1.25 * eyeScale, 0.5);
  sphere(7);
  popMatrix();
  
  pushMatrix();
  translate(-19, browY, 52);
  rotateZ(browAngle);
  box(20, 3.5, 4);
  popMatrix();
  
  pushMatrix();
  translate(19, browY, 52);
  rotateZ(-browAngle);
  box(20, 3.5, 4);
  popMatrix();
  
  float mouthW = 18;
  float mouthH = 4.5;
  if (ekspresi.equals("SMILE")) {
    mouthW = 32;
    mouthH = 11;
  } else if (ekspresi.equals("SURPRISED")) {
    mouthW = 18;
    mouthH = 18;
  } else if (ekspresi.equals("ANGRY")) {
    mouthW = 20;
    mouthH = 3.5;
  } else if (ekspresi.equals("SAD")) {
    mouthW = 15;
    mouthH = 5;
  }
  
  fill(235, 35, 35);
  pushMatrix();
  translate(0, 16, 53);
  scale(mouthW, mouthH, 5);
  sphere(0.5);
  popMatrix();
}

void gambarSegmen3D(float x1, float y1, float z1, float x2, float y2, float z2, float radius) {
  float midX = (x1 + x2) * 0.5;
  float midY = (y1 + y2) * 0.5;
  float midZ = (z1 + z2) * 0.5;
  float len = dist(x1, y1, z1, x2, y2, z2);
  
  pushMatrix();
  translate(midX, midY, midZ);
  scale(radius * 2, len, radius * 2);
  sphere(0.5);
  popMatrix();
}

// Tombol ui navigation and share
void gambarTombolKembali(String label) {
  rectMode(CENTER);
  noStroke();
  fill(200, 55, 55, 230);
  rect(96, 38, 144, 42, 10);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(15);
  text(label, 96, 37);
}

void gambarTombolShare() {
  rectMode(CENTER);
  noStroke();
  boolean hover = abs(mouseX - (width - 106)) < 82 && abs(mouseY - 38) < 21;
  fill(sedangMengirim ? color(120) : (hover ? color(25, 155, 255) : color(15, 125, 225)));
  rect(width - 106, 38, 164, 42, 10);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(14);
  text(sedangMengirim ? "MENGIRIM..." : "SHARE MASTODON", width - 106, 37);
}

void gambarStatusUpload(color teksColor) {
  if (statusUpload.length() > 0) {
    fill(teksColor);
    textAlign(RIGHT, CENTER);
    textSize(13);
    text(statusUpload, width - 24, 72);
  }
}

void mousePressed() {
  if (screenState == 0) {
    if (abs(mouseX - width / 2) < 140 && abs(mouseY - (height / 2 + 105)) < 38) {
      screenState = 1;
    }
  } else if (screenState == 1) {
    if (abs(mouseX - 96) < 72 && abs(mouseY - 38) < 21) {
      screenState = 0;
    }
    if (abs(mouseX - (width / 2 - 220)) < 170 && abs(mouseY - (height / 2 + 35)) < 155) {
      screenState = 2;
    }
    if (abs(mouseX - (width / 2 + 220)) < 170 && abs(mouseY - (height / 2 + 35)) < 155) {
      screenState = 3;
    }
  } else if (screenState == 2 || screenState == 3) {
    // Tombol kembali ke Pilih Mode
    if (abs(mouseX - 96) < 72 && abs(mouseY - 38) < 21) {
      screenState = 1;
    }
    // Tombol SHARE MASTODON di pojok kanan atas
    if (abs(mouseX - (width - 106)) < 82 && abs(mouseY - 38) < 21) {
      bagikanKeThreads(lockedExpression);
    }
  }
}
