# Ponte Android: XCSoar → relógio

Versão 0.1. No Xiaomi, a ligação com o relógio e o envio do script do XCSoar funcionam; **falta testar em segundo plano e em voo**.

```
XCSoar (script Lua) → HTTP em 127.0.0.1:4353 → app ponte → Garmin Connect → relógio
```

## Instalar

1. Instale `dist/xcnopulso-ponte.apk` no celular (precisa do Garmin Connect pareado com o relógio).
2. Abra **XC no pulso**, toque em **Ligar a ponte** e permita as notificações.
3. Nas configurações do Android, deixe a bateria do app como **Sem restrições**.
4. Abra o app no relógio e toque em **Testar no relógio**: ele deve mostrar 1234 m e +1,5 m/s.
5. Toque em **Salvar o script do XCSoar** e salve `init.lua` em `Android/media/org.xcsoar.play/lua/` (XCSoar da Play Store; no outro, `org.xcsoar/lua/`)
   (crie a pasta `lua` se não existir; se já houver um `init.lua`, junte os dois).
6. Feche e reabra o XCSoar.

## Pontos da prova

Na ponte, toque em **Escolher a pasta do XCSoar (org.xcsoar.play)** e escolha a pasta que contém 	asks (no Xiaomi,
`Android/media/org.xcsoar.play`). A ponte lê `tasks/Default.tsk` a cada 10 s, ou seja, a prova **ativada** no
XCSoar. O ponto ativo é deduzido do rumo e da distância informados pelo XCSoar; fora da prova (modo
"ir para"), a lista não é enviada. A altura de chegada só existe para o ponto ativo.

## O que chega ao relógio

Altitude, AGL, velocidade, rumo, vario, vento, MacCready, rumo e distância ao ponto, altura de
chegada no ponto e no fim da prova, velocidade da prova e delta AAT. "Girando" é calculado pela
ponte a partir do rumo.

Não chegam (o XCSoar não exporta por script): velocidade ideal, média da térmica do XCSoar e o **estado armado**. Ao armar pelo relógio, a ponte manda
o comando e avisa `ARMAR ENVIADO`; o relógio mostra `SEM CONFIRMACAO` depois de 10 s, porque não
há como confirmar. Confira no XCSoar.

## Pista e planeio para casa

A pista é onde o celular esperou parado antes da decolagem, ou onde se toca em **Marcar a pista
aqui**; sem nenhuma das duas, a largada da prova. A altura de chegada é uma **estimativa** (`~` no
relógio): razão de planeio fixa escolhida na ponte (30:1 de partida), vento e altura de segurança do
XCSoar. Não usa a polar nem o terreno. Não substitui o planeio final do XCSoar.

## A verificar no celular

- O script continua enviando com o XCSoar em segundo plano e com a tela apagada.
- Qual identificador do app o relógio aceita (a tela da ponte mostra os 4 primeiros caracteres).

## Compilar

Precisa de JDK 17, Android SDK 36 e Gradle 9.9.4:

```
gradle testDebugUnitTest assembleDebug
```

O APK de depuração sai em `%USERPROFILE%\Android\build\xcnopulso\app\outputs\apk\debug`.
