# XC no pulso · Forerunner 170

Este primeiro app nativo abre a tela Voo e usa a localização do relógio. Mostra qualidade do GPS, rumo sobre o solo em movimento, altitude GPS e velocidade. Sem posição utilizável, os valores ficam indisponíveis. A altura AGL depende da integração com os dados de terreno do XCSoar e será adicionada nessa etapa.

O [projeto da próxima versão](PROJETO-XCFLIGHT.md) detalha as telas, os modos de funcionamento, a abertura automática de GIRANDO e a integração com o XCSoar Android.

## Preparar o ROG

1. Instale Java 11 ou superior e a extensão **Monkey C** da Garmin no VS Code.
2. Use o [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/) para baixar o SDK e o perfil **Forerunner 170**.
3. Abra esta pasta no VS Code. No menu de comandos, execute **Monkey C: Verify Installation** e configure a chave de desenvolvedor local quando solicitado. Guarde a chave fora do projeto.
4. Abra `source/XcFlightApp.mc`, pressione **F5** e selecione **Forerunner 170** para compilar e abrir o simulador.

Confira no simulador a tela sem sinal e a atualização dos campos com uma posição simulada. No relógio, o primeiro teste é em solo, com o celular desligado e o GPS adquirindo posição a céu aberto.

## Preparar o Android para a integração

O primeiro teste de GPS local dispensa o celular. Para a integração, use o XCSoar e o Garmin Connect com o relógio pareado. O app Android que fará a ponte será instalado quando estiver disponível. O Android Studio só passa a ser necessário se for usado para desenvolver ou depurar essa ponte.
