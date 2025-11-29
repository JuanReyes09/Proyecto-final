import processing.serial.*;
import ddf.minim.*;

Serial myPort;
Minim minim;
AudioPlayer[] canciones = new AudioPlayer[3];
AudioInput micInput;

// Estados principales
boolean running = false;
boolean finalShow = false;
boolean silenceMode = true;

// Canciones
int currentSong = 1;

int timer = 60;
int lastSecond = 0;

// Detección de sonido
float umbralRuido = 0.001;
float nivelSonido = 0;

// Karaoke
String[][] letrasKaraoke = new String[3][30]; 
int[] lineaActual = {0, 0, 0};
float[][] tiemposLinea = new float[3][30];
float tiempoCancionInicio = 0;

// Buzzer aleatorio cuando habla
float tiempoHablando = 0;
float tiempoParaBuzzer = 3.0; // 3 segundos hablando antes de buzzer
boolean buzzerEnviado = false;

// Visuales
float circlePulse = 0;
float[] bars = new float[30];
PImage fondo;
PImage telon;
PFont vampire;
color colorLetraActual = color(255, 255, 255);
color colorLetraHablando = color(255, 100, 150);

void setup() {
  fullScreen();
  smooth(8);
  fondo = loadImage("fondo.jpeg");
  telon = loadImage("cierre.jpeg");
  vampire = createFont("VampireWars.ttf", 60);

  println("Puertos disponibles:");
  println(Serial.list());
  
  String portName = "COM6"; 
  
  try {
    if (myPort != null) {
      myPort.clear();
      myPort.stop();
      delay(500);
    }
    
    myPort = new Serial(this, portName, 9600);
    myPort.bufferUntil('\n');
    delay(2000);
    myPort.clear();
    delay(300);
    println("✓ Puerto serial conectado correctamente");
  } catch (Exception e) {
    println("✗ ERROR: No se pudo conectar al puerto " + portName);
  }
  minim = new Minim(this);
  // Cargar canciones
  try {
    canciones[0] = minim.loadFile("cancion1.mp3");
    println("✓ I Want to Break Free cargada");
  } catch (Exception e) {
    println("✗ ERROR: No se pudo cargar cancion1.mp3");
  }
  
  try {
    canciones[1] = minim.loadFile("cancion2.mp3");
    println("✓ I Was Made for Lovin' You cargada");
  } catch (Exception e) {
    println("✗ ERROR: No se pudo cargar cancion2.mp3");
  }
  
  try {
    canciones[2] = minim.loadFile("cancion3.mp3");
    println("✓ Paradise City cargada");
  } catch (Exception e) {
    println("✗ ERROR: No se pudo cargar cancion3.mp3");
  }

  // Micrófono
  try {
    micInput = minim.getLineIn(Minim.MONO, 512);
    println("✓ Micrófono inicializado correctamente");
    println("Umbral de ruido configurado en: " + umbralRuido);
  } catch (Exception e) {
    println("✗ ERROR: No se pudo inicializar el micrófono");
  }

  cargarLetras();

  // Barras
  for (int i = 0; i < bars.length; i++) {
    bars[i] = random(20, 100);
  }
}

void cargarLetras() {
   letrasKaraoke[0][0] = "I want to break free";
  letrasKaraoke[0][1] = "I want to break free";
  letrasKaraoke[0][2] = "I want to break free from your lies";
  letrasKaraoke[0][3] = "You're so self satisfied I don't need you";
  letrasKaraoke[0][4] = "I've got to break free";
  letrasKaraoke[0][5] = "God knows, God knows I want to break free";
  letrasKaraoke[0][6] = "I've fallen in love";
  letrasKaraoke[0][7] = "I've fallen in love for the first time";
  letrasKaraoke[0][8] = "Tthis time I know it's for real";
  letrasKaraoke[0][9] = "I've fallen in love, yeah";
  letrasKaraoke[0][10] = "God knows, God knows I've fallen in love";
  letrasKaraoke[0][11] = "It's strange but it's true, hey";
  letrasKaraoke[0][11] = "I can't get over the way you love me like you do";

  // Tiempos para cada línea de la canción 1
  for (int i = 0; i < 30; i++) {
    tiemposLinea[0][i] = i * 4.0; // 4 segundos por línea (ajustar según ritmo)
  }
  
  letrasKaraoke[1][0] = "Tonight I wanna give it all to you";
  letrasKaraoke[1][1] = "In the darkness there's so much I wanna do";
  letrasKaraoke[1][2] = "And tonight I wanna lay it at your feet";
  letrasKaraoke[1][3] = "'Cause girl, I was made for you";
  letrasKaraoke[1][4] = "And you were made for me";
  letrasKaraoke[1][5] = "I was made for lovin' you baby";
  letrasKaraoke[1][6] = "You were made for lovin' me";
  letrasKaraoke[1][7] = "And I can't get enough of you baby";
  letrasKaraoke[1][8] = "Can you get enough of me";

  for (int i = 0; i < 30; i++) {
    tiemposLinea[1][i] = i * 3.5; // Ajustar según ritmo
  }

  letrasKaraoke[2][0] = "Take me down to the paradise city";
  letrasKaraoke[2][1] = "Where the grass is green and the girls are pretty";
  letrasKaraoke[2][2] = "Oh, won't you please take me home";
  letrasKaraoke[2][3] = "Take me down to the paradise city";
  letrasKaraoke[2][4] = "Where the grass is green and the girls are pretty";
  letrasKaraoke[2][5] = "Take me home";
  // Continúa...
  
  for (int i = 0; i < 30; i++) {
    tiemposLinea[2][i] = i * 4.5;
  }
}

void draw() {
  readSerial();
  detectarSonido();
  
  renderBackground();
  image(fondo, 0, 0, width, height);

  if (finalShow) {
    renderFinalScreen();
    return;
  }

  if (!running) {
    renderStartScreen();
    return;
  }

  renderStageLights();
  renderKaraoke(); // Mostrar letras
  renderBars();
  renderMicIndicator();
  renderTimer();
  renderSongLabel();
  renderNarrativa();
  
  actualizarLineaKaraoke();
}

void detectarSonido() {
  if (!running || micInput == null) return;
  
  float suma = 0;
  for (int i = 0; i < micInput.bufferSize(); i++) {
    suma += abs(micInput.mix.get(i));
  }
  nivelSonido = suma / micInput.bufferSize();
  
  if (nivelSonido > umbralRuido) {
    if (silenceMode) {
      silenceMode = false;
      tiempoHablando = millis();
      buzzerEnviado = false;
      
      if (myPort != null) {
        myPort.write('S'); // LED rojo
      }
    } else {
      float duracionHablando = (millis() - tiempoHablando) / 1000.0;
      
      if (duracionHablando > tiempoParaBuzzer && !buzzerEnviado) {
        if (myPort != null && random(1) > 0.7) {
          myPort.write('T'); // Tetris
          buzzerEnviado = true;
          println(">>> BUZZER ALEATORIO ACTIVADO");
        }
      }
    }
  } else {
    if (!silenceMode) {
      silenceMode = true;
      buzzerEnviado = false;
      
      if (myPort != null) {
        myPort.write('p'); // LED verde
      }
    }
  }
}

void actualizarLineaKaraoke() {
  if (!running || canciones[currentSong - 1] == null) return;
  
  float tiempoActual = canciones[currentSong - 1].position() / 1000.0;
  float tiempoTranscurrido = tiempoActual - tiempoCancionInicio;
  
  // Buscar la línea correspondiente al tiempo actual
  for (int i = 0; i < 30; i++) {
    if (tiemposLinea[currentSong - 1][i] <= tiempoTranscurrido && 
        (i == 29 || tiemposLinea[currentSong - 1][i + 1] > tiempoTranscurrido)) {
      lineaActual[currentSong - 1] = i;
      break;
    }
  }
}

void renderKaraoke() {
  pushMatrix();
  translate(width/2, height/2 + 80);
  
  if (!silenceMode) {
    colorLetraActual = lerpColor(colorLetraActual, colorLetraHablando, 0.15);
  } else {
    colorLetraActual = lerpColor(colorLetraActual, color(255, 255, 255), 0.15);
  }
  
  textFont(vampire);
  fill(colorLetraActual);
  textAlign(CENTER);
  textSize(42);
  
  String lineaActiva = letrasKaraoke[currentSong - 1][lineaActual[currentSong - 1]];
  if (lineaActiva != null && !lineaActiva.equals("")) {
    // Efecto glow cuando habla
    if (!silenceMode) {
      fill(255, 50, 100, 100);
      text(lineaActiva, 2, 2);
      fill(255, 50, 100, 80);
      text(lineaActiva, -2, -2);
    }
    fill(colorLetraActual);
    text(lineaActiva, 0, 0);
  }
  
  // Línea siguiente
  if (lineaActual[currentSong - 1] + 1 < 30) {
    fill(150, 150, 150);
    textSize(24);
    String lineaSiguiente = letrasKaraoke[currentSong - 1][lineaActual[currentSong - 1] + 1];
    if (lineaSiguiente != null && !lineaSiguiente.equals("")) {
      text(lineaSiguiente, 0, 55);
    }
  }
  
  popMatrix();
}

void renderNarrativa() {
  textAlign(CENTER);
  textSize(18);
  
  if (!silenceMode) {
    // Cuando canta
    fill(255, 100, 100);
    text("⚠️ EL ALGORITMO DETECTÓ TU VOZ", width/2, 50);
    
    float duracion = (millis() - tiempoHablando) / 1000.0;
    if (duracion > tiempoParaBuzzer && buzzerEnviado) {
      fill(255, 50, 50);
      textSize(20);
      text("¡VUELVE A CONSUMIR! ¡NO TE DETENGAS!", width/2, 75);
    }
  } else {
    // Cuando escucha en silencio
    fill(100, 255, 150);
    text("Canta... el algoritmo te escucha", width/2, 50);
  }
}

void readSerial() {
  if (myPort == null) return;
  
  while (myPort.available() > 0) {
    String data = myPort.readStringUntil('\n');
    if (data == null) continue;

    data = data.trim();
    if (data.length() < 1) continue;

    println("RX: [" + data + "]");

    if (data.equals("START")) {
      println(">>> Iniciando karaoke...");
      stopAllSongs();
      running = true;
      finalShow = false;
      timer = 60;
      lastSecond = millis();
      currentSong = 1;
      silenceMode = true;
      lineaActual[0] = 0;
      lineaActual[1] = 0;
      lineaActual[2] = 0;
      
      myPort.write('p');
      
      playSongFromTime(currentSong, getStartTime(currentSong));
      return;
    }

    if (data.equals("NEXT")) {
      println(">>> Botón NEXT");
      
      if (finalShow) {
        stopAllSongs();
        finalShow = false;
        running = false;
        timer = 60;
        currentSong = 1;
        silenceMode = true;
        myPort.write('R');
        return;
      }

      if (running) {
        nextSongCiclico();
        playSongFromTime(currentSong, getStartTime(currentSong));
      }

      return;
    }

    if (data.equals("R")) {
      println(">>> Reset");
      stopAllSongs();
      running = false;
      finalShow = false;
      timer = 60;
      currentSong = 1;
      silenceMode = true;
      return;
    }
  }
}

int getStartTime(int song) {
  if (song == 1) return 45000; // 45 segundos - I Want to Break Free
  if (song == 2) return 60000; // 1 minuto - I Was Made for Lovin' You
  if (song == 3) return 111000; // 1:51 - Paradise City
  return 0;
}

void playSongFromTime(int n, int startTime) {
  if (canciones[n - 1] == null) return;
  
  println(">>> Reproduciendo canción " + n + " desde " + startTime + "ms");
  stopAllSongs();
  canciones[n - 1].cue(startTime);
  canciones[n - 1].play();
  tiempoCancionInicio = startTime / 1000.0;
  lineaActual[n - 1] = 0;
}

void stopAllSongs() {
  for (int i = 0; i < canciones.length; i++) {
    if (canciones[i] != null) {
      if (canciones[i].isPlaying()) {
        canciones[i].pause();
      }
      canciones[i].rewind();
      
      try {
        canciones[i].setGain(0);
      } catch (Exception e) {
      }
    }
  }
}

void nextSongCiclico() {
  currentSong++;
  if (currentSong > 3) currentSong = 1;
  println("Nueva canción: " + currentSong);
}

void renderStartScreen() {
  float blinkAlpha = map(sin(frameCount * 0.05), -1, 1, 120, 255);

  textAlign(CENTER);
  textFont(vampire);
  textSize(70);
  
  // Efecto Glow
  fill(255, 0, 80, 160);
  text("ROCK 'N' SILENCE EXPERIENCE", width/2 + 3, height/2 - 37);
  fill(255, 0, 80, 120);
  text("ROCK 'N' SILENCE EXPERIENCE", width/2 - 3, height/2 - 43);
  fill(255, 0, 80, 60);
  text("ROCK 'N' SILENCE EXPERIENCE", width/2 + 5, height/2 - 41);

  fill(255, blinkAlpha);
  text("ROCK 'N' SILENCE EXPERIENCE", width/2, height/2 - 40);

  textSize(32);
  fill(255);
  text("Presiona el botón para iniciar", width/2, height/2 + 25);
}

void renderBackground() {
  for (int y = 0; y < height; y++) {
    float inter = map(y, 0, height, 0, 1);
    int c = lerpColor(color(0), color(40, 0, 50), inter);
    stroke(c);
    line(0, y, width, y);
  }
}

void renderStageLights() {
  noStroke();
  fill(255, 0, 100, 40);
  triangle(0, 0, 100, 0, width/2, height/2);

  fill(0, 100, 255, 40);
  triangle(width, 0, width - 100, 0, width/2, height/2);
}

void renderBars() {
  for (int i = 0; i < bars.length; i++) {
    if (silenceMode)
      bars[i] = lerp(bars[i], random(50, 150), 0.1);
    else
      bars[i] = lerp(bars[i], random(5, 20), 0.2);

    float x = map(i, 0, bars.length, 100, width - 100);
    float h = bars[i];

    if (currentSong == 1) fill(255, 215, 0);
    else if (currentSong == 2) fill(150, 0, 255);
    else fill(0, 255, 100);

    rect(x, height - 80, 10, -h);
  }
}

void renderMicIndicator() {
  if (!silenceMode && frameCount % 10 < 5) {
    fill(255, 100, 0);
  } else {
    fill(silenceMode ? color(0, 255, 0) : color(255, 0, 0));
  }
  ellipse(70, 70, 40, 40);

  fill(255);
  textSize(14);
  textAlign(CENTER);
  text(silenceMode ? "CANTANDO" : "DETECTADO", 70, 105);
  
  textSize(10);
  fill(150);
  text("Nivel: " + nf(nivelSonido, 0, 3), 70, 120);
  
  if (!silenceMode) {
    textSize(11);
    fill(255, 200, 0);
    text("⚠ VOZ ⚠", 70, 135);
  }
}

void renderTimer() {
  textAlign(CENTER);
  textSize(38);
  fill(255);
  text("TIEMPO: " + timer + "s", width/2, 100);

  if (millis() - lastSecond >= 1000) {
    lastSecond = millis();
    timer--;

    if (timer <= 0) {
      endConcert();
    }
  }
}

void endConcert() {
  println(">>> FINALIZANDO...");
  
  if (canciones[currentSong - 1] != null) {
    try {
      canciones[currentSong - 1].shiftGain(canciones[currentSong - 1].getGain(), -40, 1500);
    } catch (Exception e) {
      canciones[currentSong - 1].pause();
    }
  }

  finalShow = true;
  running = false;

  if (myPort != null) {
    myPort.write('R');
  }

  timer = 0;
}

void renderSongLabel() {
  textSize(22);
  fill(255);
  textAlign(CENTER);

  String songName = "";
  if (currentSong == 1) songName = "♪ I Want to Break Free - Queen ♪";
  else if (currentSong == 2) songName = "♪ I Was Made for Lovin' You - Kiss ♪";
  else if (currentSong == 3) songName = "♪ Paradise City - Guns N' Roses ♪";
  
  text(songName, width/2, height - 20);
}

void renderFinalScreen() {
  image(telon, 0, 0, width, height);

  for (int i = 0; i < canciones.length; i++) {
    if (canciones[i] != null && canciones[i].isPlaying()) {
      canciones[i].pause();
    }
  }

  textAlign(CENTER);
  textFont(vampire);
  textSize(70);
  fill(255);
  text("FIN DEL CONCIERTO", width/2 + 3, height/2 - 41);
  
  textSize(24);
  text("Presiona el botón para volver a Rockear!", width/2, height/2 + 70);
}

void dispose() {
  println("\n========================================");
  println("Cerrando aplicación...");
  
  stopAllSongs();
  
  if (micInput != null) {
    println("Cerrando micrófono...");
    micInput.close();
  }
  
  if (minim != null) {
    println("Cerrando sistema de audio...");
    minim.stop();
  }
  
  if (myPort != null) {
    try {
      println("Enviando señal de reset al Arduino...");
      myPort.write('R');
      delay(100);
    } catch (Exception e) {
      println("No se pudo enviar reset al Arduino");
    }
  }
  
  if (myPort != null) {
    try {
      println("Cerrando puerto serial...");
      myPort.clear();
      delay(200);
      myPort.stop();
      delay(200);
      myPort = null;
      println("✓ Puerto serial cerrado correctamente");
    } catch (Exception e) {
      println("✗ Error al cerrar puerto serial: " + e.getMessage());
    }
  }
  
  println("Aplicación cerrada");
  println("========================================\n");
}

void exit() {
  dispose();
  super.exit();
}

void keyPressed() {
  if (key == 's' || key == 'S') {
    stopAllSongs();
    running = true;
    finalShow = false;
    timer = 120;
    lastSecond = millis();
    currentSong = 1;
    silenceMode = true;
    playSongFromTime(currentSong, getStartTime(currentSong));
  }
  
  if (key == 'n' || key == 'N') {
    if (finalShow) {
      stopAllSongs();
      finalShow = false;
      running = false;
      timer = 120;
      currentSong = 1;
      silenceMode = true;
    } else if (running) {
      nextSongCiclico();
      playSongFromTime(currentSong, getStartTime(currentSong));
    }
  }
  
  if (key == 'r' || key == 'R') {
    stopAllSongs();
    running = false;
    finalShow = false;
    timer = 120;
    currentSong = 1;
    silenceMode = true;
  }
  
  if (key == '+' || key == '=') {
    umbralRuido += 0.01;
    println("Umbral aumentado a: " + nf(umbralRuido, 0, 3));
  }
  
  if (key == '-' || key == '_') {
    umbralRuido -= 0.01;
    if (umbralRuido < 0.01) umbralRuido = 0.01;
    println("Umbral reducido a: " + nf(umbralRuido, 0, 3));
  }
}
