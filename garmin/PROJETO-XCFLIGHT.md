# XCFlight para Forerunner 170

O XCSoar no Android conduz a navegação, calcula a prova e grava o IGC. O XCFlight apresenta os dados no pulso e oferece instrumentos locais quando o celular está fora de alcance. O Garmin pode apontar para um alvo salvo. A seleção do alvo, o avanço da tarefa e a validação das zonas permanecem com o XCSoar.

## Leitura do XCSoar

Análise do código no commit [03f8bca](https://github.com/XCSoar/XCSoar/tree/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f).

| Interface do XCSoar | Aplicação no XCFlight |
| --- | --- |
| InfoBoxes contextuais e páginas de estado separam as informações da aeronave, da tarefa e dos tempos. | Uma leitura principal por página e páginas distintas para estado e análise. [Manual](https://download.xcsoar.org/releases/7.44/XCSoar-manual.pdf#page=23) · [Estado da tarefa](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/Dialogs/StatusPanels/TaskStatusPanel.cpp) · [Tempos](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/Dialogs/StatusPanels/TimesStatusPanel.cpp) |
| O computador de giro suaviza a taxa de curva e tem estados de entrada e saída. O localizador estima um centro com amostras e deriva de vento. O assistente visual mostra a distribuição de subida no círculo. | Detectar giro como um estado. Exibir o centro da térmica, a taxa instantânea e a média como informações independentes. [Computador de giro](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/Computer/CirclingComputer.cpp) · [Localizador](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/Computer/ThermalLocator.cpp) · [Assistente](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/Gauge/ThermalAssistantRenderer.cpp) |
| O logger grava pontos e eventos. O Pilot Event pode afetar a janela de largada e ser registrado no IGC. | Mostrar o histórico recebido em Comprovações e distinguir confirmação do XCSoar de observação local. A primeira entrega dessa tela é somente leitura. [Logger](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/Logger/LoggerImpl.cpp) · [Pilot Event](https://xcsoar.readthedocs.io/en/latest/input_events.html) |
| Lua expõe AGL, posição, diferentes tipos de vario, direção e distância até o alvo AAT, velocidade média de prova e delta AAT. Os campos do logger em Lua são principalmente de configuração. | Começar por campos documentados. Validar no Android a disponibilidade das coordenadas do alvo ativo, estado de giro, centro e média da térmica, eventos de prova e estado real do IGC. [API Lua](https://xcsoar.readthedocs.io/en/latest/lua.html) · [Tarefa em Lua](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/lua/Task.cpp) · [Logger em Lua](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/lua/Logger.cpp) |

## Telas e botões

A tela redonda de 390 × 390 usa fundo preto, números brancos grandes, divisórias finas e uma leitura principal por página. Sinal, forma ou rótulo acompanham as cores. [Referência do Forerunner 170](https://developer.garmin.com/connect-iq/device-reference/fr170/)

| Tela | Conteúdo e comportamento |
| --- | --- |
| **Voo** | Altura AGL em destaque quando houver referência de terreno válida. Seleção de 1 a 5 campos entre AGL, rumo sobre o solo, velocidade sobre o solo, altitude GPS e taxa vertical. Sem AGL válida, mostrar `—`. Se selecionada, a altitude GPS tem rótulo separado. |
| **Navegação** | Seta e distância ao alvo ativo, com nome e índice quando recebidos. Em AAT, usar o alvo ajustado dentro do setor. Em Híbrido sem enlace, calcular direção e distância ao ponto salvo usando GPS local e identificar **Ponto salvo**. Suprimir o campo correspondente quando faltar coordenada, posição ou referência de direção. |
| **Térmica · GIRANDO** | Mostrador em m/s ou ft/min. O arco vai do zero até a agulha, em verde na subida e vermelho na descida. Valor instantâneo no centro, pino laranja para a média após a integração, ponto verde para o centro estimado, seta âmbar de saída no mesmo círculo central e seta roxa para a origem do vento, com velocidade. Aberta manualmente durante cruzeiro, a tela usa o título **TÉRMICA**. |
| **Prova** | Nome, tipo, estado, perna ativa, pontos e distância restante. Delta AAT somente quando aplicável e válido. Sinal positivo significa chegada estimada após o mínimo. Largada, chegada, zonas e avanço são estados recebidos do XCSoar. |
| **Configurações** | Modo Garmin, XCSoar ou Híbrido, campos de Voo, quantidade de campos, unidades, escala, abertura automática de GIRANDO e som opcional. Diagnóstico com qualidade do fix, barômetro, fonte ativa, idade do último pacote e revisão da tarefa. A contagem de satélites depende de validação no dispositivo. |
| **Comprovações** | Estado do IGC quando informado e histórico curto de largada, pontos, chegada e PEV, com UTC e origem. Observação do relógio = **Local**. Evento recebido = **Confirmado pelo XCSoar**. A escrita no IGC só é indicada quando o logger a confirmar. |
| **Estatísticas** | Velocidade média da prova, tempo e percentual em curva, ganho e média da térmica atual e da última térmica. Os dados locais informam o período monitorado. |
| **Tempos** | Voo total, prova total, tempo de alijamento, delta AAT e ETA final. Sem previsão de alijamento do XCSoar, admitir cronômetro explícito **Manual**. O relógio pode manter uma estimativa de tempo de prova a partir da largada conhecida. A confirmação de chegada e os totais da prova dependem do Android. |

- **UP / DOWN** percorrem Voo, Navegação, Térmica, Prova, Tempos e Estatísticas. **START** abre a lista de telas ou confirma a opção em foco. Comprovações e Configurações ficam acessíveis pela lista.
- **BACK** em GIRANDO retorna com um toque à página anterior e suprime a reabertura automática na mesma térmica. Em menus, volta um nível. O encerramento da sessão fica no menu com confirmação.
- A abertura automática pode ocorrer em Voo, Navegação, Térmica e Prova. Menus, edição e confirmações conservam o foco. Uma transição adiada só vale enquanto a mesma térmica estiver ativa.
- Métrico usa m, km, km/h e m/s. Imperial usa ft, mi, mph e ft/min. A escala nominal de vario preserva os limites da prévia, ±10 m/s e ±2.000 ft/min. Cálculos e transporte usam SI. O som começa desativado até ser testado no relógio.

## Modos de funcionamento

| Dados | Garmin | XCSoar | Híbrido |
| --- | --- | --- | --- |
| Posição, rumo e velocidade | GPS local. | Dados válidos recebidos do XCSoar. GPS local visível no diagnóstico. | XCSoar quando recente, GPS local quando necessário, com origem indicada. |
| Subida e giro | Vario barométrico estimado e detector pelo curso GNSS. | Estado de giro e taxa vertical recebidos. | Preferir XCSoar e usar o detector e o vario locais quando a fonte remota faltar. |
| AGL, vento e centro da térmica | Indisponíveis na primeira entrega local. | Valores recentes e válidos do XCSoar. | Exibir quando disponíveis pelo XCSoar. Dados vencidos viram `—`. |
| Tarefa e navegação | Um alvo previamente salvo pode ser selecionado manualmente para direção e distância locais. | O XCSoar fornece a tarefa e o alvo ativos. | Na perda do enlace, mostrar os dados salvos como tais e recalcular apenas a orientação até o ponto salvo. |
| IGC e eventos | Histórico anteriormente sincronizado e observações locais identificadas. | Estado e eventos reportados pelo Android. | Sem enlace, manter histórico e indicar **Estado do IGC desconhecido**. |

O modo escolhido persiste. A troca automática de fonte ocorre em Híbrido e é visível. Taxa barométrica local, vario compensado e netto têm significados diferentes. Ao mudar a fonte ou o tipo, reiniciar a janela da média. Nenhum modo autoriza o Garmin a avançar a prova no Android.

## Detecção de térmica

**Cruzeiro → Candidata → Confirmada → Saída → Cruzeiro.** A candidata volta a Cruzeiro quando perde evidência. Uma curva que retoma antes da confirmação de saída volta a Confirmada na mesma térmica.

1. **Candidata remota.** Exigir estado de voo e giro válidos do XCSoar e ascensão sustentada da aeronave. Se a fonte só fornecer netto, exigir evidência adicional de ganho de altitude ou vario correspondente à subida da aeronave.
2. **Candidata local.** Sessão de voo armada, movimento confirmado, posição utilizável e barômetro válido. Calcular mudança de curso com diferença angular normalizada em 0°/360°. Parâmetros iniciais para replay e calibração em solo são 12 s ou mais de curva predominante no mesmo sentido, pelo menos 90° acumulados, taxa suavizada de curva acima de 4°/s durante a evidência e média barométrica acima de +0,5 m/s. Nenhum número é um limiar validado.
3. **Confirmada.** Emitir uma abertura por térmica e guardar a página anterior. BACK fecha a página sem interromper a coleta e inibe outra abertura no mesmo giro. Um período curto de afundamento no círculo não encerra por si só a térmica. A média é integrada em amostras válidas da mesma série e aparece como pino somente após cobertura suficiente.
4. **Saída.** Confirmar após curso estabilizado ou perda sustentada de evidência, inicialmente por 10 s. Rearmar a abertura ao retornar a Cruzeiro. Se GIRANDO ainda estiver visível e tiver sido aberta automaticamente, restaurar a página anterior. Em Híbrido, preservar a supressão manual durante a troca de fonte da mesma térmica. Em perda simultânea de fontes, expirar os indicadores, mantendo o retorno por BACK disponível.

## Projeto Monkey C e integração Android

1. **Reutilizar a base.** Manter `XcFlightApp`, o alvo `fr170`, o ícone e o layout já desenhado em `FlightView`. Transferir o callback de posição, a verificação de expiração e o timer para o ciclo de vida da sessão. Hoje `FlightView.onHide()` desativa o GPS, o que interromperia as amostras durante a navegação entre páginas. Um delegado de botões opera as telas e um controlador reage às transições do detector.
2. **Separar aquisição, seleção e apresentação.** O módulo de dados recebe amostras locais e remotas e entrega às telas um estado com valor, origem, tipo, idade e validade. O detector consome as amostras e emite transições de giro. O controlador de telas aplica a preferência de abertura e resolve BACK. A aquisição acompanha ativação, suspensão e retomada do app.
3. **Validar um alvo real.** Primeiro enviar um ponto de teste pelo Garmin Mobile SDK. Depois usar o XCSoar Android instalado. Validar posição do alvo e revisão antes de salvar. Para AAT, a distância e a direção são expostas em Lua, mas precisamos confirmar uma fonte para as coordenadas do alvo ativo. Centro nominal do setor e alvo ajustado são campos distintos. [Garmin Mobile SDK](https://developer.garmin.com/connect-iq/core-topics/mobile-sdk-for-android/) · [API Lua do XCSoar](https://xcsoar.readthedocs.io/en/latest/lua.html) · [Formato de prova](https://xcsoar.readthedocs.io/en/latest/task_file.html)
4. **Escolher a origem da telemetria.** Provar quais campos a versão do XCSoar instalada no Android consegue exportar. Lua serve para um ensaio curto com os campos documentados. A chamada HTTP espera pela resposta e o script em execução bloqueia a interface do XCSoar. Para operação contínua, avaliar um exportador assíncrono se faltarem dados ou se o ensaio bloquear a interface. [Manual Lua](https://xcsoar.readthedocs.io/en/latest/lua.html) · [Cliente HTTP do XCSoar](https://github.com/XCSoar/XCSoar/blob/03f8bca89652612f50b3aa20f40b9ddf9efa5e4f/src/lua/Http.cpp)
5. **Definir o contrato do enlace.** Telemetria versionada com ID de sessão, sequência, horário ou idade da amostra, origem, tipo e medidas em SI. Prova com ID, revisão e alvo. Eventos com ID estável, hora UTC, nível de confirmação e origem. Identificar mensagem repetida, fora de ordem, inválida ou de sessão antiga. Começar os ensaios com expiração de 5 s para posição e vario, 10 s para direção e distância recebidas e 30 s para vento. AGL e centro também dependem de validade explícita. Prazos finais dependem da cadência e latência medidas.
6. **Persistir dados de continuidade.** Salvar preferências, prova e alvo mais recentes e um histórico curto de eventos. Usar relógio monotônico para contagens durante a sessão e reconciliar eventos após retomada ou reconexão. Preservar a definição e a cobertura de cada estatística. [Posicionamento Garmin](https://developer.garmin.com/connect-iq/api-docs/Toybox/Position/Info.html) · [Sensores Garmin](https://developer.garmin.com/connect-iq/api-docs/Toybox/Sensor/Info.html)

## Entregas e validação

| Entrega | Critério para avançar |
| --- | --- |
| **1. Instrumentos locais e botões** | Rodar no simulador e testar a céu aberto com o Android desligado. Trocar de tela mantendo GPS e amostragem. Verificar legibilidade, posição parada, perda de sinal e suspensão/retomada. |
| **2. Térmica local e GIRANDO** | Reproduzir térmicas e curvas isoladas, voo reto em ascensão, afundamento durante giro, baixa velocidade, perda de GPS e cruzamento de 0°/360°. Medir latência, falsos positivos, abertura única, retorno manual e rearme. |
| **3. Ponte Android e Navegação** | Sincronizar o alvo, desligar o enlace e caminhar verificando mudança de seta e distância em Híbrido. Exercitar os três modos, o Android com tela bloqueada, reconexão, mudança de alvo AAT e mensagens duplicadas ou antigas. |
| **4. Prova, Comprovações, Estatísticas e Tempos** | Reproduzir um IGC no XCSoar e comparar largada, pontos, chegada, delta AAT, médias e cronômetros. Cobrir reinício, meia-noite, lastro manual e perda de enlace. Confirmar que evento local não aparece como gravado no IGC. [Ferramentas de replay do XCSoar](https://xcsoar.readthedocs.io/en/latest/test_debug_utilities.html) |

A primeira implementação da próxima versão começa pela sessão de sensores e a navegação por botões. Esta especificação estabelece o comportamento esperado, com calibração e validação pendentes no simulador e no Forerunner físico.
