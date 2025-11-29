
const int ledVerde = 23;
const int ledRojo  = 2;
const int buzzer   = 4;
const int boton    = 22;

bool conciertoActivo = false;
unsigned long lastPress = 0;
const unsigned long debounce = 300;

// Sonido de error
bool tocandoError = false;
unsigned long tiempoError = 0;
int faseError = 0;

void setup() {
  pinMode(ledVerde, OUTPUT);
  pinMode(ledRojo, OUTPUT);
  pinMode(buzzer, OUTPUT);
  pinMode(boton, INPUT_PULLUP);

  Serial.begin(9600);
  
  // Estado inicial - todo apagado
  resetEstado();
  delay(1500);
  
  while(Serial.available()) {
    Serial.read();
  }
}

void loop() {

  // Leer botón
  if (digitalRead(boton) == LOW) {
    if (millis() - lastPress > debounce) {
      lastPress = millis();

      if (!conciertoActivo) {
        Serial.println("START");
        Serial.flush();
        conciertoActivo = true;
      } else {
        Serial.println("NEXT");
        Serial.flush();
      }
      
      delay(50);
    }
  }
  if (tocandoError) {
    tocarSonidoError();
  }

  // Leer instrucciones de Processing
  while (Serial.available()) {
    char c = Serial.read();
    if (c == 'p') {
      digitalWrite(ledVerde, HIGH);
      digitalWrite(ledRojo, LOW);
      noTone(buzzer);
      tocandoError = false;
      faseError = 0;
    }
    else if (c == 'S') {
      digitalWrite(ledVerde, LOW);
      digitalWrite(ledRojo, HIGH);
      tocandoError = true;
    }
    else if (c == 'R') {
      resetEstado();
    }
  }
}

void tocarSonidoError() {
  unsigned long ahora = millis();
  
  switch(faseError) {
    case 0: // Primer tono bajo
      if (ahora - tiempoError >= 0) {
        tone(buzzer, 200);
        tiempoError = ahora;
        faseError = 1;
      }
      break;
      
    case 1: // Espera primer tono
      if (ahora - tiempoError >= 150) {
        faseError = 2;
        tiempoError = ahora;
      }
      break;
      
    case 2: // Segundo tono más bajo
      if (ahora - tiempoError >= 0) {
        tone(buzzer, 150);
        tiempoError = ahora;
        faseError = 3;
      }
      break;
      
    case 3: // Espera segundo tono
      if (ahora - tiempoError >= 150) {
        faseError = 4;
        tiempoError = ahora;
      }
      break;
      
    case 4: // Silencio breve
      noTone(buzzer);
      if (ahora - tiempoError >= 100) {
        faseError = 0; // Reinicia el ciclo
        tiempoError = ahora;
      }
      break;
  }
}
void resetEstado() {
  conciertoActivo = false;
  digitalWrite(ledVerde, LOW);
  digitalWrite(ledRojo, LOW);
  noTone(buzzer);
  tocandoError = false;
  faseError = 0;
}