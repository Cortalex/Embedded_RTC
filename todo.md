- Lab2

- [x] Correggere formula sul .c
- [x] Prendere dati con valori diversi di voltaggio. modificare nome variabile matlab
- [x] Controllare 15tick cambio marcia avanti e indietro
- [x] Aggiungere check e test Volt negativi 
- [x] Screenshot vari, con valori diversi di voltaggio
- [x] Fare i plot per FOTFA e tangent per metterli nel report
- [x] Decidere metodo per scelta del voltaggio
- [x] Calcolare Ki e Kp
- [x] Open Loop su matlab e C

- Lab3
- [ ] Riprendere tutti i valori, con anche integrativo
- [ ] Implementare keypad
- [ ] convertire da immagine a plot matlab
- [ ] Velocità della ruota + veloce a quanto arriva in FC

- lab4
Aggiorna VBATT e VSAT in main.c:
#define VBATT   7.4f   // oppure la tensione misurata col tester
#define VSAT    6.0f   // va bene, basta che sia <= VBATT

Sposta Init_SX1509() DOPO MX_I2C1_Init():
Nel main(), sposta Init_SX1509(); dentro /* USER CODE BEGIN 2 */ (dopo tutte le MX_..._Init()), così quando inizializzi il sensore di linea la periferica I2C1 è già accesa. 

resettare I1 e I2 nel datalogger
 