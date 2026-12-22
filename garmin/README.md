# XCFlight v0.4 - Telas e Conectividade (experimental)

**Para:** Garmin Forerunner 170 (`fr170`, sem requisito de Music).  
**Estado:** código-fonte entregue para compilação no SDK Connect IQ local do usuário. Ainda não testado fisicamente nem validado em voo.

## O que mudou

- Telas independentes: Voo, Navegação, Térmica, Prova, Tempos, Estatísticas, Comprovações e Configurações.
- Configurações > Conectividade, com contador de mensagens recebidas e idade do último pacote, e Diagnóstico do GPS/pressão.
- UP/DOWN alternam as seis telas principais, START abre o seletor das oito páginas, MENU abre Configurações, BACK retorna.
- Em Configurações, UP/DOWN escolhem item e START confirma: modo Garmin / XCSoar / Híbrido, abrir GIRANDO automaticamente, Conectividade, Diagnóstico, Voltar.
- Preferências salvas em `Application.Storage`, identificador do app mantido.
- `FlightSession` recebe GPS mesmo ao alternar páginas; dados vencidos são suprimidos. Mostrador local de variação vertical é **estimativa da altitude disponibilizada pelo Garmin**, não um vario aeronáutico calibrado.
- Callback de mensagens Android Connect IQ com validação mínima de versão, sessão e sequência; demonstra a recepção, mas **não existe ainda aplicativo Android Bridge** neste pacote.
- O estado `IGC: DESCONHECIDO` é intencional: **não há garantia de registro IGC pelo relógio**.

## Compilar no Windows (sem apagar a versão anterior)

1. Extraia o ZIP em uma pasta nova, por exemplo `Downloads\XCFlight-v04`.
2. Abra o PowerShell dentro da pasta `garmin` extraída.
3. Execute:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\build-fr170.ps1" -RunSimulator
```

O script procura automaticamente o SDK e a **chave de desenvolvimento existente** em `%LOCALAPPDATA%\XCFlight\Keys\developer_key.der`; não cria nem envia chaves. Compila em `garmin\bin\XCFlight-v04-fr170-AAAAMMDD-HHMMSS.prg` e abre o simulador. Preserve os executáveis e fontes das versões anteriores.

### Testes funcionais

- Confira que START abre a lista de telas; UP/DOWN escolhem a página, START confirma e BACK retorna.
- Em Configurações, altere modo para Garmin, XCSoar e Híbrido; reabra o aplicativo e verifique persistência.
- Abra Configurações > Conectividade: sem aplicativo Android instalado, o esperado é `SEM LINK`, RX `0`, idade `--` e `AGUARDANDO ANDROID`.
- Selecione Diagnóstico: veja contador GPS, qualidade, altitude Garmin e pressão (podem ser `--` no simulador).
- Em XCSoar sem conexão, velocidade/altitude e rumo devem mostrar `--`, não dados Garmin misturados.
- Em Híbrido sem conexão, os instrumentos Garmin válidos podem aparecer. Rotulação `G` e `X` mostra a origem.
- Tela GIRANDO pode ser aberta manualmente pelo seletor; a abertura automática a partir de mensagens de XCSoar só poderá ser testada com ponte Android e telemetria válidas.

## O que ainda nao está implementado

1. Aplicativo Android Bridge que obtém e envia dados reais do XCSoar.
2. Seleção **por sensibilidade e primeiro a mudar** no modo Híbrido; por enquanto usa remoto recente quando existente, senão local. A lógica de confiança/histerese requer testes com ambas as fontes.
3. Detecção *local* de térmica, filtros calibrados, centração, seta de vento, provas/AAT, histórico de IGC, estatísticas reais e navegação ao alvo.
4. Validação de compilação no SDK Windows 9.3.1, do sensor físico e de todas as funções no relógio.

Ver `PROTOCOLO-ANDROID.md` e `PROJETO-XCFLIGHT.md`.

**Segurança:** Não use esta versão como único instrumento de navegação nem como prova de registro IGC; mantenha XCSoar e equipamento aeronáutico adequado como fontes primárias.
