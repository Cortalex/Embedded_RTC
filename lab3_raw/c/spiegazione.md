# Spiegazione delle modifiche per il Keypad in `main_2.c`

Questo documento riassume cosa è stato implementato in `lab3_raw/c/main_2.c` (a partire da `lab3_raw/c/main.c`) e quali operazioni vanno eseguite sul PC di laboratorio in STM32CubeIDE prima di compilare ed eseguire il codice.

---

## 1. Cosa è stato fatto in `main_2.c`

Come richiesto in `Slides/lab3/lab3.pdf` (Sezione 2.1, bonus) e seguendo il funzionamento del keypad visto in `Slides/lab1/lab1.pdf` e `lab1/c/lab1_es45.c`:

1. **Include aggiuntivi (`USER CODE BEGIN Includes`)**:
   - `#include <stdlib.h>` per `atoi()`.
   - `#include "SX1509_Registers.h"` e `#include "SX1509_Utils.h"` per l'inizializzazione e i registri dell'expander I2C SX1509.

2. **Variabili e define (`USER CODE BEGIN PD` / `PV`)**:
   - `#define KPAD_BUF_SIZE 6` (dimensione buffer cifre, senza `;` finale).
   - `keypadLayout[4][4]`: mappatura dei tasti del tastierino (`0-9`, `*`, `#`, `A-D`).
   - `volatile float ref_velocity1 = 15.0f;` e `volatile float ref_velocity2 = 15.0f;`: velocità di riferimento in rad/s per i due motori (inizializzate a `15.0f` come in `main.c`).

3. **Inizializzazione SX1509 nel `main()` (`USER CODE BEGIN 2`)**:
   - Aggiunta la chiamata `Init_SX1509();` dopo il reset dell'LCD (`HAL_Delay(1000)`), prima di avviare `TIM6`.

4. **Gestione interrupt del keypad (`HAL_GPIO_EXTI_Callback`)**:
   - Alla pressione di un tasto, il pin `PF4` (`GPIO_PIN_4`) genera un interrupt EXTI.
   - Nella callback vengono letti `REG_KEY_DATA_1` (colonne) e `REG_KEY_DATA_2` (righe) dall'indirizzo I2C `SX1509_I2C_ADDR2 << 1` su `hi2c1` (necessario anche per sbloccare l'interrupt successivo dell'SX1509).
   - La funzione helper `decode_sx1509_line()` converte i valori `254, 253, 251, 247` negli indici `0..3`, scartando eventuali letture non valide (es. rilascio tasto).
   - **Comandi da tastierino**:
     - **`0`–`9`**: inseriscono le cifre della velocità di riferimento (in rad/s).
     - **`*`**: inverte il segno (`+` / `-`), permettendo di impostare velocità negative (es. `*15#` oppure `15*#` imposta `-15.0` rad/s).
     - **`#`**: conferma e applica la velocità inserita al target selezionato.
     - **`A`**: seleziona **solo Motore 1** (e azzera il buffer di digitazione).
     - **`B`**: seleziona **solo Motore 2** (e azzera il buffer di digitazione).
     - **`C`**: seleziona **entrambi i motori** (modalità predefinita all'avvio).
     - **`D`**: stop immediato / reset (`ref_velocity1 = 0.0f; ref_velocity2 = 0.0f;`).

5. **Controllo PI (`HAL_TIM_PeriodElapsedCallback`)**:
   - Sostituito il valore fisso `ref_velocity = 15.0f` con `ref_velocity1` e `ref_velocity2` aggiornati dal keypad.

6. **Configurazione GPIO/EXTI (`MX_GPIO_Init`)**:
   - Separata la configurazione di `GPIO_EXTI4_KPAD_IRQ_Pin` (`PF4`) impostandola su `GPIO_MODE_IT_FALLING` e `GPIO_NOPULL` (in `main.c` era `GPIO_MODE_IT_RISING`).
   - Rimosso `GPIO_EXTI2_PROXY_TOF_SENS_IRQ_Pin` (`PF2`) dall'init EXTI.
   - Aggiunta l'abilitazione NVIC per `EXTI4_IRQn` con priorità `(1, 0)`.

---

## 2. Cosa fare sul PC di laboratorio (STM32CubeIDE)

Poiché STM32CubeIDE rigenera `MX_GPIO_Init()` e `stm32f7xx_it.c` a partire dal file `.ioc`, e il progetto di Lab 3 potrebbe non avere i file header dell'SX1509:

### A. Aggiungere i file `.h` dell'SX1509
Copiare dal progetto di **Lab 1** nella cartella `Core/Inc/` del progetto di **Lab 3**:
- `SX1509_Registers.h`
- `SX1509_Utils.h`

*(Nota: `main_2.c` non usa `printf`, quindi `print_utils.h` non è necessario.)*

### B. Modifiche al file `.ioc` (Device Configuration Tool)
Aprire il file `.ioc` del progetto Lab 3 e verificare/modificare quanto segue:

1. **Pin `PF4` (`GPIO_EXTI4_KPAD_IRQ`)**:
   - Modalità: `GPIO_EXTI4`.
   - In **System Core > GPIO > PF4**:
     - GPIO mode: **External Interrupt Mode with Falling edge trigger detection** (`GPIO_MODE_IT_FALLING`).
     - GPIO Pull-up/Pull-down: **No pull-up and no pull-down** (`GPIO_NOPULL`).

2. **Pin `PF2` (`GPIO_EXTI2_PROXY_TOF_SENS_IRQ`)**:
   - Come indicato nel warning di `lab1.pdf` (Sezione 2.2), disabilitare l'interrupt su `PF2` impostando il pin in **Reset state**.

3. **Abilitare l'interrupt EXTI4 nell'NVIC**:
   - Andare in **System Core > NVIC** (oppure nella tab NVIC di GPIO).
   - Spuntare **EXTI line4 interrupt** (`Enabled`).
   - Impostare **Preemption Priority = 1**, **Sub Priority = 0** (importante: deve avere priorità numericamente maggiore, cioè meno prioritaria, di `SysTick` che è a `0`, altrimenti `HAL_I2C_Mem_Read` con timeout dentro la callback EXTI può bloccarsi).

4. **Verificare `I2C1`**:
   - Assicurarsi che `I2C1` sia attivo (dovrebbe già esserlo nel progetto base).

5. **Salvare il `.ioc` e rigenerare il codice**:
   - Salvare (`Ctrl+S`) per far rigenerare `stm32f7xx_it.c` (che così includerà `EXTI4_IRQHandler()`) e `MX_GPIO_Init()`.
   - Sostituire `Core/Src/main.c` con il contenuto di `lab3_raw/c/main_2.c` (oppure copiare le sezioni `USER CODE` di `main_2.c` nel `main.c` rigenerato).

---

## 3. Esempi rapidi di utilizzo in laboratorio

- Impostare **15 rad/s** su entrambi i motori: premere `1` `5` `#`
- Impostare **-10 rad/s** su entrambi i motori: premere `*` `1` `0` `#`
- Impostare **20 rad/s** solo sul Motore 1: premere `A` `2` `0` `#`
- Impostare **-12 rad/s** solo sul Motore 2: premere `B` `*` `1` `2` `#`
- Tornare a controllare entrambi i motori: premere `C`
- Fermare entrambi i motori (`0 rad/s`): premere `D`
