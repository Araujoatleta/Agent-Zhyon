# AXYON no iPhone com o Hermes dentro

O app do iPhone instalado por sideload (Sideloadly ou AltStore) pode levar o **Hermes Agent dentro dele**. O Hermes é o
cérebro e o próprio iPhone é o corpo: o AXYON pensa e age **sem computador nenhum**. Um computador Windows ou Linux
continua sendo uma opção: pareado, ele acrescenta a casa dele, os agentes (Claude Code, Codex…) e a carteira.

## Instalar

1. No GitHub, aba **Actions** → **iPhone (sideload)** → a última execução verde → baixe o artefato
   **AXYON-iPhone-Hermes** (é um .zip com o `AXYON-iPhone-Hermes.ipa` dentro).
2. No computador, abra o **Sideloadly** (ou AltStore), arraste o .ipa, entre com o seu Apple ID e instale, como o app
   anterior. O ícone aparece como **AXYON**.
3. No iPhone: **Ajustes → Geral → VPN e Gerenciamento de Dispositivo** → confie no seu Apple ID. Com Apple ID grátis,
   o app precisa ser reinstalado a cada 7 dias (o Sideloadly faz isso de novo com o mesmo arquivo).
4. No iOS 16 ou mais novo, na primeira vez: **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor** → ligue (o
   iPhone reinicia e pergunta de novo: confirme).

## Genesis no iPhone

Abra **Chat → … → Genesis** ou use o cartão **Genesis** no núcleo. Não é preciso configurar
um provedor de chat para usar os formulários, os cálculos, o PDF ou o laboratório manual.
Os 30 modelos são pontos de partida editáveis no próprio app. Os campos, as etapas e as
regras formam um aplicativo interno. Eles não instalam um novo ícone no iOS.

### Teste rápido em modo avião

1. Escolha **Climatização → Criar e abrir → Novo registro**. Preencha o cliente e o equipamento.
2. Em **Itens do orçamento**, informe Higienização, quantidade 2 e preço unitário 250,50.
   Informe 170,50 como custo e escreva uma nota interna. Salve.
3. Confira o total de R$ 501,00 e a diferença de R$ 330,50. Avance uma etapa e abra **Versões**
   para conferir a versão anterior. **Proposta** permite revisar e exportar o PDF no iPhone.
   Revise os campos personalizados, que aparecem na proposta. O custo interno, os anexos
   e as observações internas são omitidos.
4. Em **Cenários**, compare o fluxo de caixa de 12 meses mudando o volume, os gastos fixos
   e o prazo para receber. Com oito serviços por mês, pagamento à vista e sem despesas
   fixas, o cenário base resulta em R$ 31.728,00. O cálculo supõe demanda constante
   e não inclui impostos, inadimplência, juros ou investimentos iniciais.
5. Feche e reabra o aplicativo. Pesquise pelo cliente em **Busca**. Teste também
   **Equipe** para calcular remuneração e comissão a partir dos campos do formulário.

### Recursos do projeto

- **Criar aplicativo** permite escolher um modelo ou sugerir uma estrutura por objetivo.
  Sem modelo local, a sugestão procura palavras-chave no catálogo. Com modelo, os nomes
  propostos são revisáveis. Há até dez campos, sete etapas e oito cálculos entre dois campos.
  Exemplo de regra com porcentagem: `Comissão = Vendas % Percentual`. O resultado não é
  somado automaticamente aos itens faturados. Para mudar o esquema, duplique o aplicativo.
- **Fontes e memória** copia para a ficha trechos selecionados de registros da memória,
  transcrições, última leitura da câmera, medidas de ambientes 3D e arquivos do Linux.
  Use o menu **…** para abrir os captadores e o globo para pesquisar. Confirme medidas,
  identificadores e textos antes de usar. O registro mantém uma cópia, sem sincronização
  automática com a fonte original. **Memorizar** cria uma nota separada, consultável pelo Hermes.
- **Equipe local** alterna instruções para dez especialidades no mesmo modelo. Uma rodada
  consulta até três perfis em sequência com trechos da ficha e do parecer anterior. A análise
  local exige um modelo compatível selecionado. Cada parecer pode ser anexado à ficha.
  **Rascunho no Hermes** prepara texto para revisar ao voltar ao chat. Só envie depois de
  conferir o conteúdo e o provedor do chat.
- **Relações e decisões** mostra coincidências de campos e deixa você vincular fichas
  entre projetos. Registre uma decisão com seu motivo. Só **Usar como preferência** leva
  o texto para as instruções compartilhadas da equipe. Na busca, filtre os registros por
  palavra antes de consultar a IA. A resposta usa trechos das cinco primeiras fichas.
- **Preferências** configura consulta, revisão ou preparação de proposta após salvar. São
  modos de trabalho do Genesis. O acesso ao Linux e aos demais módulos do app é separado.
  A ficha permite agendar aviso no iPhone. Confira a autorização de notificações e reagende
  se mudar a data ou restaurar uma versão.
- **Processos** reaproveita sequências do Linux. Após etapas bem-sucedidas, em **Tarefas**,
  escolha **Guardar processo**. Confira as informações dos scripts antes de salvar. A próxima
  execução muda a pasta automática da tarefa e preserva os demais caminhos do script. Cada
  etapa exige revisão. Não guarde senhas. O registro do terminal inclui comandos e entradas.
- **Laboratório de ferramentas** aceita funções em MicroPython ou JavaScript. A variável
  `entrada` é uma string. Revise o código, execute o teste e confira a saída. A biblioteca
  só aceita a função quando a saída coincide com a esperada. Um exemplo bem-sucedido não
  prova que todos os casos funcionam. O teste executa dentro do Linux, pode alterar `/mnt`
  e substitui a cópia de recuperação. Evite programas e entradas que contenham segredos.

No iPhone a base SQLite do Genesis armazena um documento de até 12 MB, com oito versões
anteriores por ficha e os 180 eventos mais recentes. O armazenamento fica no contêiner
do app. Excluir o app pode apagar a base. CSVs e PDFs são exportações parciais. Excluir
uma ficha não remove cópias em documentos, memórias, notas ou mensagens já enviadas.

## Computador Linux no iPhone

Em **Chat → … → Linux**, espere o terminal exibir a versão do kernel e `/mnt`.
Também dá para abrir **Linux** na grade do núcleo. O app traz o emulador v86, o kernel
e o sistema Buildroot no próprio IPA. Para conferir, ligue o modo avião e execute

```sh
mkdir -p projeto
lua -e 'print(6*7)' > projeto/resposta.txt
cat projeto/resposta.txt
```

Abra **Arquivos** e toque em **projeto/resposta.txt**. O conteúdo esperado é `42`.
Feche o app, abra novamente e rode `cat projeto/resposta.txt`. Em **Terminal**, deslize
os atalhos para encontrar **Gerar relatório**. O Linux cria um HTML e abre a prévia.

* **Terminal** executa scripts BusyBox sh com Lua, awk, MicroPython e QuickJS. Use
  `micropython arquivo.py` e `qjs arquivo.js`. Os dois últimos rodam no Linux emulado,
  com bibliotecas diferentes do CPython do Hermes e do Node.js. **Testar** no editor
  prepara o comando no terminal para revisão. Cada execução começa em
  `/mnt`, sem entrada interativa, com limite de 25 segundos e 32 KiB de saída.
  A máquina tem 96 MiB de RAM emulada. O iOS pode suspendê-la quando o app sair da tela.
* **Arquivos** importa, cria, edita e exporta documentos. Só `/mnt` persiste entre
  inicializações, com até 512 itens, 4 MiB por arquivo e 12 MiB ao todo no iPhone. Links e arquivos
  especiais ficam de fora. Se o salvamento falhar, reduza o conteúdo antes de sair.
* **Globo** abre um navegador HTTPS separado. Digite uma pesquisa para abrir o Google.
  **Salvar texto em /mnt** copia o endereço, o título e até 120 mil caracteres da página.
  A pesquisa precisa de internet. O Linux permanece sem rede.
* **IA local** usa o modelo selecionado em **Cérebro local**. No iPhone 14 Pro Max,
  escolha um GGUF já instalado ou baixe um pelo catálogo antes de desconectar.
  Para resumir um arquivo, abra-o e toque em **Analisar**. A IA recebe os primeiros
  3.800 caracteres. **Sugerir comando** permite revisar e editar o script no terminal.
* **Chat do Hermes** usa o provedor configurado no próprio chat. Peça “Use iphone_linux
  para rodar uname -sr”. Revise o comando antes de aprovar. Ele pode alterar arquivos.
  Depois, confira a saída e decida se quer enviá-la ao provedor ou recusá-la.

O código de empacotamento em `NotchBuddy/Hermes/Linux/package.py` verifica SHA-256
dos arquivos na compilação. O botão de informações do terminal inclui os créditos,
a licença do v86 e a opção de reiniciar a máquina.

### Tarefas com o Linux

Em **Linux → Tarefas**, experimente **Planilha de exemplo**. Revise e execute a primeira
etapa. Feche e reabra o aplicativo se quiser testar a retomada. A segunda etapa usa
Lua para somar as despesas por categoria. Abra `totais.csv` no registro. O gráfico
deve mostrar Livros (107), Transporte (54) e Café (35). Os dados são de demonstração.
**Inventário do projeto** usa `du` no Linux e grava a lista de tamanhos em KiB.
Ambas as opções funcionam sem modelo e sem rede.

Com um modelo em **Cérebro local**, descreva um objetivo e toque em **Planejar com IA**.
O modelo recebe nomes de arquivos e trechos do histórico da tarefa, inclusive erros,
e propõe uma etapa de cada vez. Leia o script inteiro e edite se necessário.
**Executar etapa** libera só aquele script. O ciclo para em até cinco execuções.
Uma interrupção não autoriza a próxima etapa. Confira os arquivos e a saída mesmo
quando o modelo disser que terminou. Os modelos pequenos podem repetir comandos
ou não seguir o formato esperado. Use **Replanejar** se necessário.

O app mantém o último registro no iPhone, incluindo comandos e trechos da saída.
**Salvar registro** cria uma cópia em texto no espaço de trabalho. Para compartilhá-la,
abra o documento no editor e toque em **Exportar**. **Nova** descarta o registro
da última tarefa e mantém seus arquivos.

**Restaurar** substitui todo o conteúdo de `/mnt` pelo que havia antes da primeira
etapa da última tarefa ou do último comando aprovado do Hermes. Há uma única cópia.
Veja a data antes de confirmar. Edições posteriores também serão desfeitas.
Comandos digitados diretamente no terminal não criam pontos de recuperação.

### Comparar fontes no aparelho

No globo, abra uma página HTTPS e toque em **Salvar texto em /mnt**. Repita para
as outras fontes. Em **Arquivos → Preparar pesquisa com páginas salvas**, marque de
uma a quatro páginas e escolha **Levar para IA local**. Edite a pergunta e toque em
**Perguntar**. A IA recebe até 3.750 caracteres divididos entre as fontes. A opção
**Salvar em /mnt** inclui títulos e URLs no final da resposta. Esses links indicam o
material fornecido ao modelo. Confira se cada conclusão corresponde à fonte citada.

O gráfico CSV apresenta até seis valores da segunda coluna, ordenados por magnitude,
considerando as primeiras 249 linhas de dados. A primeira linha deve conter o cabeçalho.
O cálculo de totais é feito pelo script na tarefa de exemplo.

## Primeiro uso

1. Abra o AXYON. O orbe acorda: o Hermes leva alguns segundos para iniciar dentro do iPhone na primeira vez.
2. Toque em **Dê um cérebro ao Hermes** (ou **Ajustes → Cérebro**) e escolha:
   - **ChatGPT** (a sua assinatura, sem chave): toque em **Entrar com o ChatGPT**, copie o código, toque em **Abrir a
     OpenAI**, cole o código e confirme. Esse login é só deste iPhone, separado do computador.
   - **Google Gemini** (chave grátis): **Pegar uma chave grátis no Google AI Studio**, copie a chave, cole e toque em
     **Usar este cérebro**.
   - **OpenRouter**, **Anthropic** ou **outro compatível com OpenAI** (o seu servidor): cole a chave (e o endereço).
   As chaves ficam nas Chaves (Keychain) deste iPhone e não vão para backup.
3. Pronto: escreva ou fale no **Chat**.

## O que ele faz pelo iPhone

Peça normalmente, por texto ou voz (o microfone do chat; uma pausa envia):

- **Lembretes e notificações**: *"me lembra às 18h de pagar a conta"*, *"o que tenho de lembrete?"*, *"marca como
  feito"*. A notificação chega mesmo com o app fechado.
- **Calendário**: *"o que eu tenho hoje e amanhã?"*, *"marca reunião sexta às 10h com o João"*.
- **Contatos e mensagens**: *"qual o telefone da Ana?"*, *"manda um WhatsApp para a Ana dizendo que chego às 8"*: ele
  abre o WhatsApp (ou Mensagens, Mail, Telefone) com tudo preenchido, e **você** envia. Ele nunca envia nem liga
  sozinho.
- **Atalhos**: *"roda o meu atalho Boa noite"*. Os Atalhos do iPhone fazem quase tudo (alarmes, Foco, Wi-Fi, cenas
  da Casa da Apple): crie o atalho uma vez e peça ao AXYON pelo nome.
- **Apps e links**: abrir o Maps com um endereço, o YouTube, o Spotify, uma página.
- **O iPhone**: bateria, armazenamento, onde você está, lanterna, música (tocar, pausar, próxima), ler em voz alta, a
  área de transferência.
- **Web**: *"pesquisa o horário da farmácia aqui perto"*, *"lê esta página e me resume"*. Sem chave nem conta.
- **Memória**: o Hermes lembra do que você contar e das conversas anteriores, como no computador.
- **Ajudantes**: num trabalho longo, o Hermes divide partes com ajudantes dele (delegação), como no computador.

## Fotos e arquivos

O **+** ao lado do campo de mensagem manda para o Hermes **fotos** (da galeria ou da **câmera**) e **arquivos** (do
app Arquivos ou do iCloud Drive): PDF, Word, Excel, CSV, texto. Um cérebro que enxerga (ChatGPT, Gemini, Claude)
recebe a própria foto; outro recebe a foto descrita antes. O PDF é lido no próprio iPhone (as páginas escaneadas,
com o reconhecimento de texto do iPhone) e o texto vai junto com a sua mensagem; o Hermes consegue ler de novo
qualquer arquivo que você mandou. *"O que diz esta nota?"*, *"resume este extrato"*, *"lança estas operações na minha
carteira"*. Os arquivos ficam na pasta do próprio AXYON, por um mês no máximo.

Com o ChatGPT como cérebro (ou o OpenRouter), o Hermes também **cria imagens** (*"desenha…"*): elas aparecem embaixo da
resposta, e um toque compartilha ou salva.

## Google: Gmail, Planilhas, Drive, Documentos e Agenda

No computador, a skill google-workspace do Hermes faz o login rodando scripts num terminal, e nenhum app de iPhone
pode fazer isso. Aqui o próprio AXYON faz o login no Google, dentro do app, com **o seu cliente OAuth do Google
Cloud** (o mesmo que você fez para o gog ou para o Hermes no computador serve).

1. Uma vez, no Google Cloud (uns 5 minutos): crie um projeto, ative as APIs do Gmail, Sheets, Drive, Docs e Calendar,
   crie um cliente OAuth do tipo **App para computador (Desktop app)**, adicione a sua conta como usuário de teste
   (Público-alvo) e baixe o JSON.
2. **Ajustes → Google → Escolher o arquivo JSON do cliente** (ou cole o ID e a chave secreta do cliente), ou mande o
   JSON no chat e peça *"conecta o meu Google"*.
3. **Entrar com o Google**: a própria página do Google abre dentro do AXYON; entre e permita (se o Google disser que o
   app não foi verificado: Avançado → ir para o seu app). O AXYON termina sozinho. Se a página depois de permitir não
   carregar, copie o endereço dela e cole em Ajustes → Google, ou no chat.

Depois é só pedir: *"o que tem de novo no meu Gmail?"*, *"procura no e-mail o relatório do BTLG11"*, *"lê a aba AXYON
da minha planilha"*, *"lança esta operação na minha planilha"*, *"acha o meu plano 2027 no Drive"*, *"coloca a
assembleia na minha agenda do Google"*. Um rascunho vai para os rascunhos do Gmail; **um e-mail só é enviado quando você
toca em Enviar** no cartão que o AXYON mostra no chat. A sua senha nunca passa pelo AXYON: o login é a página do
Google, e o AXYON guarda o acesso do Google na pasta do Hermes, como o Hermes faz no computador.

## Tarefas agendadas

O **cron** do próprio Hermes funciona no iPhone: *"todo dia útil às 9h, me diga como estão o BTLG11 e o LVBI11 em
relação aos meus tetos"*, *"daqui a 2 horas, me lembra de pagar o DARF com o valor"*. A resposta de cada tarefa chega
como **notificação**; uma tarefa que deve ficar quieta quando não há nada a dizer ("só me avisa se…") fica quieta.
**Ajustes → Tarefas agendadas** mostra as tarefas; para mudar ou tirar uma, peça no chat.

Na hora certa com o AXYON aberto. Com o AXYON fechado, o iOS acorda o app **algumas vezes por dia** (com a
Atualização em 2º Plano ligada), e a tarefa que venceu roda nessa hora: nenhum app de iPhone pode se acordar a cada 5
minutos. Para alertas em minutos durante o pregão, o AXYON do computador acompanha os preços enquanto está aberto e
pode avisar o iPhone (no computador: Ajustes → Celular → Notificações com o Coucou fechado).

## Os superpoderes, dentro do iPhone

O mesmo motor dos superpoderes do computador roda dentro do app, sem computador:

- **Carteira**: *"como está a minha carteira hoje?"*, *"quanto está o GARE11?"*. Com os dados oficiais da B3, da CVM,
  do FundosNet e do Banco Central (lidos na hora que você pergunta), e os preços do pregão pelo Google Finance (com
  uns 15 minutos de atraso).
- **Registrar o que você fez**: *"hoje comprei 10 GGRC11 a 9,20"*, *"cola a minha carteira"* (texto do Investidor10 ou
  da corretora), *"o meu teto para TIMS3 é 21,50"*. Fica guardado neste iPhone e aparece na aba Carteira.
- **FIIs e empresas**: valor patrimonial, P/VP, dividendos e se são sustentáveis, data-com e pagamentos, assembleias;
  os balanços de uma empresa e a sua tese conferida item a item.
- **Preço teto** (Bazin, Bazin projetivo, Graham, Peter Lynch) e as oportunidades abaixo do teto.
- **Plano, impostos e decisões**: o caminho até as suas metas por classe, o DARF do mês e a declaração anual, o
  diário de decisões e o *comitê* antes de decidir.
- **Estudos, inglês e treino**: o plano do concurso, os cartões de revisão, a aula de inglês com as empresas da sua
  carteira, o treino do dia e *"como é o meu dia hoje?"*.

Nada disso compra, vende, paga ou envia: o AXYON só registra e calcula. O kit de conteúdo do mês continua no
computador.

**Alertas com o AXYON fechado** (Ajustes → Superpoderes, desligados até você ligar): uma notificação quando um ativo
cai abaixo do seu preço teto ou volta para cima dele, num dia forte de um ativo ou da carteira, e quando um ativo está
abaixo do teto, cada coisa uma vez; e de manhã, uma vez, **o seu dia** (data-com e pagamentos, DARF, decisões para
rever, estudos, treino e a aula de inglês). Quem decide quando o AXYON pode olhar é o iOS (algumas vezes por dia, conforme você
usa o iPhone, e só com **Ajustes → Geral → Atualização em 2º Plano** ligada para o AXYON); **Verificar agora** olha
na hora. Só a B3, a CVM, o FundosNet, o Banco Central e o Google Finance são lidos; nada sobre você é enviado.

Cada coisa que o iPhone protege (calendário, lembretes, contatos, localização, notificações) o iOS pergunta na
primeira vez. **Ajustes → O que o AXYON pode usar** mostra o que está liberado.

## A Carteira: a sua carteira consolidada

A aba **Carteira**, a primeira, onde o AXYON abre, é um consolidador de carteira no estilo do Investidor10: você lança
as suas compras e vendas e o código do AXYON calcula o resto.

- **Lançamentos**: **+** (ou **Novo lançamento**): Compra ou Venda, o código (GARE11, BBAS3…), a data, a quantidade, o
  preço por cota e os custos (corretagem, taxas; opcional). O preço médio inclui os custos, como na nota de
  corretagem; uma venda realiza o resultado contra o preço médio do dia; uma venda de mais cotas do que você tinha
  naquela data, ou o mesmo lançamento duas vezes, é recusada com o motivo. Toque e segure um lançamento para apagar
  (recusado enquanto uma venda posterior precisa daquelas cotas).
- **O que a sua planilha já tem**: quando o ativo já está na carteira que o computador lê da sua planilha, o primeiro
  lançamento pergunta se é **uma compra nova, somada às N que você tem** (essas cotas entram antes como **Saldo
  inicial**, pelo preço médio da planilha) ou **parte do histórico dessas N** (lance todas as compras e vendas: a
  posição passa a ser o que elas somam). Os lançamentos feitos no iPhone valem acima da cópia do computador.
- **Cotações sozinhas**, como o GOOGLEFINANCE da planilha, de graça e com atraso: durante o pregão da B3 o AXYON lê o
  Google Finance (cerca de 15 minutos de atraso) e lê de novo a cada 2 minutos enquanto a aba está aberta; depois do
  pregão, o fechamento da B3. A linha embaixo do patrimônio diz de onde e de quando é a cotação.
- **Patrimônio e resultado**: o total, a variação do dia, o investido, o resultado (R$ e %), o realizado nas vendas
  (tudo e o do ano), os proventos de 12 meses e o yield on cost; classe por classe e ativo por ativo: quantidade,
  preço médio, cotação, dia, valor, resultado, peso e meta.
- **Proventos recebidos, provisionados e anunciados**, contados pelas cotas que você tinha no fim de cada data-com:
  **A receber** (a data-com passou e o pagamento ainda vai cair: os provisionados do Investidor10), **Anunciados,
  data-com à frente**, **Recebidos**, e um ano deles em barras, mês a mês. Fundos: os rendimentos e amortizações do
  FundosNet; ações: os dividendos e JCP que a empresa anunciou na B3, com data-com e data de pagamento. O JCP aparece
  líquido dos 15% de IR retidos na fonte. O provento de um ativo sem lançamento é contado pelas cotas de hoje e marcado
  **estimado**.
- Toque num ativo: a cotação, os números, **Comprar** / **Vender**, os proventos e lançamentos só dele, e a pasta dele.
- **Nunca um provento de antes da compra**: um ativo com lançamentos conta o que eles tinham em cada data-com. Um
  ativo da planilha sem lançamento: num mês que a sua tabela **Proventos pagos** registra, ela decide (só conta se
  ela registra aquele ativo pagando naquele mês, pelas cotas que o valor indica); fora do registro, vale o dia que
  você informar no ativo (**Desde quando você tem?**) ou o dia em que ele chegou; sem prova, nada já pago é contado, e
  o que ainda vai ser pago é uma estimativa. As outras classes de um fundo (recibos de subscrição como BTLG13) não
  são a cota.
- **Um provento recebido em outro lugar**: **+ → Provento recebido** (ou **Lançar um provento recebido** na aba
  Proventos): o ativo, o dia do pagamento, a data-com se você souber, e o valor (ou o valor por cota e as cotas), como
  a corretora ou o Investidor10 mostram. Conta como recebido, no lugar do que as fontes do AXYON dão para esse ativo e
  dia; segure-o na lista para remover. Um fundo vendido nos últimos treze meses continua tendo os avisos lidos, então
  os proventos que pagou enquanto você tinha contam. No chat, o AXYON Core lê e corrige a carteira sozinho (*"lança o
  provento de R$ 16,82 do BTCI11 de 15/10"*, *"remove a compra de GARE11 duplicada"*).
- **Backup** (o disco no canto de cima, à esquerda, da Carteira): **Excel, completo** (o resumo, as posições, os
  lançamentos e os proventos em abas, e uma aba oculta com tudo o que o AXYON guarda, os julgamentos do tribunal
  também), **CSV** (os registros, um por linha) e um **relatório em PDF**, para salvar no Arquivos, no iCloud Drive ou
  mandar para você mesmo. **Importar um arquivo** traz um backup do AXYON de volta como era (antes, uma cópia da
  carteira atual é guardada); os arquivos de Negociação e Movimentação da B3 somam os lançamentos e proventos deles.
- **Ficha do ativo** (no alto da pasta): o que merece atenção primeiro, os indicadores, um ano de proventos por cota,
  o VP mês a mês contra a cotação, quanto te paga por mês e o número mágico, os preços-teto, e cada número que os
  relatórios deram, relatório a relatório.
- **Onde aportar** (Carteira): o valor do mês distribuído cota por cota rumo às suas metas, com os motivos, deixando de
  fora o que o tribunal mandou evitar. **Imposto de renda** (Carteira): Bens e Direitos em 31/12 prontos para copiar,
  rendimentos isentos, dividendos, JCP e vendas com o DARF. Ao lado, quanto o seu dinheiro rendeu ao ano contra o CDI.
- **Pastas**: cada ativo de que o AXYON guarda algo tem a sua pasta (na aba Investimentos e a partir do ativo): os
  julgamentos do tribunal (os 12 últimos), os documentos lidos com os resumos, a tese e as suas decisões, para abrir
  de novo quando quiser.
- **Aparência** (Ajustes): três visuais a partir dos designs escolhidos, Aurora, Cobre e Oceano: a noite com as suas
  luzes atrás de cada tela, vidro fosco com borda de luz, um acento que brilha e uma barra de vidro flutuante com o
  chat como uma esfera de luz no meio.

Os lançamentos ficam no iPhone: não são escritos na sua planilha nem mandados para o computador. Renda fixa não tem
lançamento (fica como a planilha tem). Nada é comprado nem vendido aqui.

## Investimentos: o tribunal, o estagiário e as pastas

- **O tribunal se reúne sozinho**: sempre que o estagiário traz um documento novo de um ativo (relatório gerencial,
  fato relevante, assembleia), o comitê se reúne sem esperar por você, e o julgamento vai para a pasta do ativo. Cada
  julgamento acontece num tribunal desenhado em código: o juiz-presidente abre a sessão, o estagiário entra com o
  documento, a defesa do ativo (parecer A) e a promotoria da sua carteira (parecer B) falam, os cinco jurados (as
  mentes) votam e levantam as plaquinhas, o perito-auditor lê a auditoria, e o juiz bate o martelo na sentença. Embaixo,
  a transcrição digita o que cada um fala, com as fontes; pausar, tudo de uma vez, do começo, e os autos completos a um
  toque. As teses vivas, a semana em três minutos e o aprender saíram da tela.


A aba **Investimentos**, a segunda, é a tela de investimentos do AXYON, no design de uma tela de estatísticas:
grafite, um anel de segmentos grossos e arredondados em cores suaves com o total no meio, a legenda em duas colunas,
uma pílula para escolher **Carteira** ou **Proventos**, **Classe | Ativo**, um carrossel de meses para os proventos e
**Histórico** embaixo (as suas posições, como antes). Todo número é calculado pelo código do AXYON a partir das
fontes oficiais; o cérebro só lê e vota, e diz de onde vem cada ponto. Os relatórios saem sempre em português.

- **Os proventos são os da sua planilha**: quando a sua planilha do Google tem a tabela **Proventos pagos** (os meses
  nas colunas, o total de cada mês, os ativos linha a linha), o computador lê a cada 3 horas e manda junto com a cópia
  da carteira; o anel mostra esses valores (R$ 82,27 em outubro, se é o que a planilha diz), indica **Sua planilha ·
  consultado em …**, e um mês em que os anúncios dos fundos discordam mostra os dois. Sem a tabela, os anúncios vezes
  o que você tinha.
- **Metas por ativo**: a coluna **Percentual Ideal** (ou **Meta**) da sua planilha, ou **… → Metas por ativo** na aba
  Investimentos. O comitê pesa cada ativo contra a meta antes de qualquer parecer sobre comprar mais.
- **O comitê de cinco mentes, auditado**: pergunte *"comprar 100 cotas de GGRC11?"*. Antes, o código junta os
  **fatos**, numerados (F1…), cada um com a fonte, a data de referência, o dia da consulta, a conta (o P/VP diz o dia
  do preço e o mês do VP; R$ 0,083 continua R$ 0,083 até o DY; o DY de 12 meses e o anualizado pelo último rendimento
  são dois fatos) e um status: confirmado, calculado, estimativa, ausente ou divergente (duas fontes que discordam).
  Um analista de valuation, o jurídico e governança, um contador forense, um gestor de risco e um estrategista macro
  votam, cada um com quanta certeza tem, a justificativa e pontos marcados como fato, cálculo, hipótese, estimativa ou
  dado ausente, citando F3 ou a página de um documento (D1 p.4), e o que faltou. Depois, o código confere cada número
  contra o que foi citado, transforma em neutro um voto contra que só se apoia em dado ausente, mantém um veto só com
  critério objetivo (concentração só acima do dobro da sua meta ou de um quarto da carteira), e um **auditor** (o
  cérebro de novo) revisa tudo, corrige as mentes que precisar e escreve os dois pareceres finais: **A, o ativo**
  (positivo, neutro, negativo) e **B, na sua carteira** (aumentar, manter, reduzir, evitar novo aporte) — um ativo
  bom acima da meta pode ter A positivo e B evitar novo aporte, e votar contra uma compra nunca é recomendar venda. O
  veredito mostra os **Alertas críticos** separados dos **Pontos materiais** e das **Observações**, a lista **A
  verificar**, os pontos de cada mente com um selo quando o código os achou na fonte, e as **Fontes**: toque em F3
  para ver a fonte, as datas e a conta, ou em D1 p.4 para o texto da página e o link do documento. Termina com uma
  **pergunta**: a decisão é sua. As mentes são arquétipos, nunca pessoas reais.
- **O estagiário que lê tudo**: os relatórios gerenciais, fatos relevantes, assembleias e ofertas dos seus fundos
  (FundosNet) e os fatos relevantes, comunicados e releases das suas empresas (a lista da CVM, uma vez por semana) são
  baixados e lidos no iPhone (PDFKit, as páginas escaneadas pelo reconhecimento de texto do próprio iPhone); o código
  acha os números com as páginas (vacância, inadimplência, rendimento e resultado por cota, LTV, cap rate, cotistas) e
  o que mudou desde o relatório anterior; o AXYON Core resume só o que importa, página por página.
- **Tese viva**: escreva com as suas palavras por que você tem um ativo (*"P/VP abaixo de 1,05; DY acima de 9%;
  vacância até 10%"*); cada condição com número é conferida no preço e a cada relatório novo. Quando sai um documento
  que importa ou uma tese quebra, o comitê **se reúne sozinho** quando o AXYON Core está rodando, e você recebe uma
  notificação (com os alertas de **Ajustes → Superpoderes** ligados).
- **Sua semana em 3 minutos**: um roteiro feito pelo código do AXYON com os seus registros (a carteira contra a
  semana passada, as maiores altas e quedas, os proventos que caíram e os que vêm, o que o estagiário leu, as teses,
  o comitê), lido em voz alta pela voz do iPhone; **Gerar o áudio** salva um arquivo de som para enviar (o WhatsApp
  recebe como áudio), **WhatsApp** abre com o texto escrito, e um lembrete todo domingo se você quiser.
- **Aprenda com a sua carteira**: modo aprendiz (o comitê, o estagiário e a semana explicam cada termo na primeira
  vez), um glossário com o valor de cada termo nos seus próprios ativos, flashcards dos seus ativos, uma carteira de
  treino com dinheiro de mentira pelos preços reais (contra a sua real e o CDI) e o seu placar pessoal (quando você
  diz que tem certeza, quantas vezes acerta, pelo diário de decisões).

A sua carteira fica no iPhone. Os documentos são públicos e lidos uma vez no próprio iPhone; o cérebro que você
escolheu só é chamado para resumir um documento e para as reuniões do comitê (duas respostas: as mentes e o auditor).
Nada é comprado nem vendido: isto não é recomendação de investimento.

## A casa direto pelo iPhone (sem computador)

Na aba **Casa → +** você adiciona os aparelhos que o próprio iPhone controla pelo Wi-Fi de casa:

- **TV Samsung** (Tizen, desde 2016): **Procurar neste Wi-Fi** ou digite o endereço da TV. Na primeira vez a TV pergunta
  na tela se permite o **AXYON**: aceite. Depois: ligar/desligar, volume, canais, abrir apps, setas do controle.
- **Android TV ou TV box** (inclusive Android 4.4): no aparelho, **Configurações → Sobre → toque 7 vezes em
  Versão/Build**, depois **Opções do desenvolvedor → Depuração USB** e **Depuração de rede/ADB pela rede (porta 5555)**.
  Adicione pelo endereço; o aparelho pergunta **“Permitir depuração USB?”**: marque **Sempre permitir** e aceite. A
  chave fica nas Chaves do iPhone.
- **Home Assistant**: o endereço (ex.: `http://homeassistant.local:8123`) e um **token de longa duração** (no Home
  Assistant: seu perfil → Segurança → Tokens de acesso de longa duração → Criar token). Luzes, tomadas, players,
  cortinas, cenas e scripts aparecem sozinhos. Fechaduras e alarmes nunca.

Depois é só pedir no chat: *"liga a TV da sala"*, *"abre o YouTube na TV do quarto"*, *"apaga a luz da sala"*,
*"aumenta 5 de volume"*. Tomadas e interruptores pedem o seu **Face ID** antes. Na primeira busca o iOS pergunta se
o AXYON pode usar a **rede local**: permita (Ajustes → Privacidade e Segurança → Rede Local → AXYON).

Ligar uma TV que está totalmente desligada pela rede nem sempre dá: o iOS não deixa apps mandarem o sinal de
"acordar" para a rede toda. Deixe ligada nas TVs Samsung a opção **Ligar com o celular** (Configurações → Geral →
Rede → Configurações avançadas).

Também entram, cada um pela própria API local (sem nuvem):

- **Roku TV** (TCL, AOC, Philco…): controle, volume, canais, apps (Netflix, YouTube…). Se recusar: na TV,
  Configurações → Sistema → Configurações avançadas do sistema → Controle por apps móveis → Acesso à rede: Padrão.
- **Philips Hue**: o endereço do bridge (no app Hue: Configurações → Meu sistema Hue). Aperte o **botão redondo** em
  cima do bridge quando o AXYON pedir. Entram as lâmpadas, os cômodos (“Sala (todas)”) e as cenas, com brilho e
  **cores** (“deixa a sala azul”, “luz quente no quarto”).
- **Shelly** (Gen1 e Gen2+) e **Tasmota/Sonoff**: tomadas, relés, dimmers e lâmpadas, com o login deles desligado.
  Cada relé vira uma tomada.
- **WLED**: fitas de LED, com brilho, cores e presets.
- **Webhooks**: qualquer coisa que tenha um endereço que a dispara — uma rotina da **Alexa** (pelo Voice Monkey),
  **IFTTT**, SmartThings, um webhook do Home Assistant. O endereço fica nas Chaves do iPhone.

## Rotinas: o seu dia no piloto automático

No alto da aba **Casa**, **Rotinas**: uma rotina tem um nome, o que a dispara e os passos, feitos em ordem.

- **O que dispara**: um toque no ▶︎; a **Siri** (*“Rodar Boa noite no AXYON”*); um **horário** em dias escolhidos;
  **chegar** ou **sair** de um lugar marcado no mapa (o iOS acorda o AXYON mesmo fechado, com a localização
  **“Sempre”**; o AXYON não guarda por onde você anda e te avisa o que fez); e qualquer automação do app **Atalhos**
  (um horário no minuto exato, uma etiqueta NFC, conectar ao CarPlay, um alarme parado, um Foco…) com a ação
  **“Rodar rotina do AXYON”**, que roda sem perguntar e com o app fechado.
- **Os passos**: um aparelho (qualquer ação que ele tenha: ligar, brilho, cor, abrir um app na TV, uma cena),
  **todas as luzes/TVs/ventiladores/tomadas** de uma vez (TVs e tomadas só desligam), uma **notificação**, um
  **lembrete** (daqui a X minutos), **falar** algo, **música**, a **lanterna**, um dos seus **Atalhos**, abrir um
  link, **esperar**, e **perguntar ao AXYON Core** — a resposta chega como notificação (*“meu dia: agenda,
  lembretes, clima e a carteira”*).
- **Ideias prontas**: Cheguei em casa, Saindo de casa, Bom dia, Boa noite, Modo cinema e Foco.
- **No chat**: *“toda noite às 23h desliga as luzes e a TV e me diz o que tenho amanhã”* — o AXYON monta a rotina, te
  mostra os passos e só guarda com o seu **Face ID**.
- **“Perguntar ao AXYON”** pela Siri ou num atalho: a pergunta e a resposta ficam no chat.

Com o AXYON aberto, as rotinas de horário rodam na hora; fechado, o iOS o acorda algumas vezes por dia. Para o minuto
exato com o app fechado, use a automação do app Atalhos. Abrir links e Atalhos só funciona com o iPhone
desbloqueado.

## O Núcleo: o que roda no chip do próprio iPhone

O **chip** no canto superior esquerdo do chat abre o Núcleo: o trabalho pesado que o iPhone faz sozinho, sem mandar
nada para um servidor calcular. Precisa do AXYON aberto (o iOS suspende um app que sai da tela).

- **Olhos**: a câmera passando pelos modelos de visão da Apple no aparelho, umas três vezes por segundo: o texto à
  frente lido enquanto você se move, QR codes e códigos de barras, rostos, animais e o que é a cena. O que ele acha
  vira um toque: a linha digitável de um boleto ou um código Pix copiado, a pasta de um ticker aberta, um link, um
  vencimento virando lembrete. Uma pergunta sobre o que está na frente (*“o que é isto?”*, *“tem algo errado
  aqui?”*) manda aquele único quadro, com o texto lido, para o AXYON Core.
- **Ouvidos**: grave uma teleconferência de resultados, uma aula ou uma reunião, ou traga um arquivo de áudio ou
  vídeo. O reconhecimento de fala da Apple no aparelho transforma em texto com os tempos, em pedaços cortados nos
  silêncios, então horas passam; o áudio é apagado assim que vira texto. A transcrição vai para a memória, para o
  chat ou para o cérebro local resumir, e para o estagiário como documento do ativo de que trata (o tribunal se
  reúne sobre ela). O ditado no aparelho daquele idioma precisa estar instalado (Ajustes do iPhone → Geral →
  Teclado → Ditado).
- **Memória**: tudo que o estagiário leu, cada veredito, decisão e tese, as transcrições e as suas notas, cortados
  em trechos e indexados no iPhone, buscados **pelo sentido** (o modelo de frases da Apple para português) e pelas
  palavras juntos. *“o que os relatórios disseram sobre vacância?”* acha o trecho, o documento e a página. O AXYON
  Core também busca nela (`memory_search`) e guarda notas (`memory_note`).
- **Cérebro local**: um modelo de linguagem que pensa no iPhone sem internet. Baixe um uma vez (um arquivo GGUF do
  Hugging Face, de um link que você vê: Qwen 2.5 1.5B, cerca de 1,1 GB, ou Llama 3.2 3B, cerca de 2 GB, para os 6 GB
  de um 14 Pro Max; Gemma 3 4B para 8 GB; Qwen 2.5 7B para 12 GB; ou qualquer link GGUF seu) e o llama.cpp o roda no
  processador gráfico. Num iPhone com Apple Intelligence (15 Pro em diante, iOS 26), o modelo da própria Apple já
  está lá, sem baixar nada. As respostas se baseiam nos trechos da memória, e ele resume uma transcrição de horas
  em partes. Não é o AXYON Core: um modelo desse tamanho é mais fraco, não usa ferramentas e pode errar com
  confiança.
- **Radar do mercado**: todos os fundos imobiliários negociados na B3, não só os seus: dois anos de informes mensais
  da CVM cruzados com as cotações da B3, cada fundo com uma nota (desconto 25 %, renda frente ao mercado 25 %,
  estabilidade do valor patrimonial 20 %, cotistas 10 %, liquidez 10 %, regularidade 10 %) e alertas (*armadilha de
  rendimento?*, *desconto muito fundo*, *cotistas saindo*). Um ranking para começar um estudo, nunca uma
  recomendação. Também em `wealth_wallet` com `do=radar`.
- **Futuros**: até 100.000 futuros da sua carteira, mês a mês, em todos os núcleos do chip: o seu aporte mensal e
  cada provento reinvestidos, em dinheiro de hoje. A faixa de um futuro ruim a um bom, o ano em que a renda chega à
  sua meta, e três choques (preços caem 30 %, dividendos caem 20 %, seu maior pagador para). Não é previsão: as
  premissas estão escritas na tela. Também em `wealth_wallet` com `do=simulate`.
- **Casa em 3D**: num iPhone com LiDAR, ande ao longo das paredes de um cômodo: o RoomPlan mede o cômodo, as portas,
  as janelas e os móveis, e o AXYON guarda o cômodo para girar e dar zoom. Ponha seus aparelhos onde eles ficam e
  toque neles no cômodo para ligar ou desligar.
- **Modo base**: no carregador com o AXYON aberto, a tela fica ligada (um relógio escuro que se move) e o AXYON vira
  o computador da casa: rotinas de horário no minuto certo, o estagiário lendo, a memória indexando e o mercado
  varrido uma vez por dia.

## As telas

- **Carteira** (a primeira, onde o app abre): o consolidador: patrimônio, resultado, os ativos por classe, os
  lançamentos mês a mês e os proventos recebidos, a receber e anunciados, com as cotações atualizando sozinhas.
- **Investimentos**: o anel da carteira e dos proventos, o comitê, o estagiário, as teses, a semana e o aprender; em
  **Histórico**, o total, o dia, cada posição com o seu preço teto e os ativos que você acompanha.
- **Chat**: a conversa com o Hermes, com cada passo que ele dá (lendo a carteira, agendando, pesquisando…), parar,
  ditado e leitura em voz alta; o **chip** no alto abre o **Núcleo** (olhos, ouvidos, memória, cérebro local, radar,
  futuros, casa em 3D e o modo base).
- **Casa**: os aparelhos que o iPhone controla sozinho e, com um computador pareado, a casa dele.
- **Ajustes**: o cérebro, as permissões, os alertas dos superpoderes, os agentes do computador, o computador
  (opcional) e o resto dos ajustes do app.

Um comando de um agente do computador esperando o seu OK aparece acima de qualquer aba, com Permitir (Face ID) e
Negar. O app fala português (definido uma vez; **Ajustes do iOS → AXYON → Idioma** muda).

## Com um computador (opcional)

**Ajustes → Computador (opcional) → Computador Windows ou Linux** pareia como antes (código ou QR). Com ele pareado:

- a **carteira** do AXYON do computador (posições, os seus tetos, os últimos preços e os avisos da aba do AXYON) passa
  para o iPhone sempre que ele se conecta, e fica guardada: com o computador desligado, o Hermes do iPhone continua
  respondendo sobre ela, com os preços de agora. Cada cópia nova do computador substitui as posições do iPhone: com
  um computador, ele e a sua planilha continuam sendo o registro;
- a **casa** do computador aparece na aba Casa e o Hermes pode ligar e desligar os aparelhos dela;
- os **agentes** do computador aparecem em **Ajustes → Agentes no computador**, e um comando esperando o seu OK
  aparece acima de qualquer aba, com Permitir/Negar;
- o **chat com o AXYON do computador** e os ajustes do assistente de lá continuam em Ajustes.

Fora de casa, use o Tailscale nos dois ([IPHONE_PC.pt-BR.md](IPHONE_PC.pt-BR.md)).

## Limites do iOS

- O iOS suspende os apps pouco depois de saírem da tela: o Hermes pensa com o AXYON aberto. Uma resposta em andamento
  ganha o meio minuto que o iOS dá para terminar, e uma notificação traz a resposta.
- O shell emulado só enxerga o sistema Linux e os arquivos copiados para ele.
  O Hermes precisa de aprovação para executar scripts nele. O navegador fica separado.
- **Uso do computador** (o mouse e o teclado que o Hermes usa pelo cua-driver no Mac ou no PC) não tem como existir
  no iPhone: o iOS não deixa nenhum app ver ou tocar na tela de outro app, com sideload ou não. O que mais chega perto:
  os **Atalhos** (*"roda o meu atalho…"*: os Atalhos alcançam quase todo ajuste e muitos apps), os links que abrem um
  app já preenchido, e o AXYON do computador pareado, que usa a tela dele.
- Se o Hermes não iniciar, o início mostra o motivo; feche o AXYON no seletor de apps e abra de novo.

## Se o app fechar sozinho ou o Hermes não iniciar: o REA

O [REA](https://github.com/morluto/rea) lê o IPA e os relatórios de falha do iPhone sem executar nada. Num computador
com o [Node.js](https://nodejs.org) 22 ou 24:

1. **O que o IPA carrega** (Info.plist, frameworks, o Python, as permissões):
   `npx -y rea-agents@latest inspect-artifact AXYON-iPhone-Hermes.ipa`
2. **Um relatório de falha do iPhone**: no iPhone, **Ajustes → Privacidade e Segurança → Análise e Melhorias → Dados
   de Análise**, procure um arquivo que começa com **Coucou** (o nome do programa do AXYON), toque nele e compartilhe
   (AirDrop ou e-mail para você mesmo). No computador:
   `npx -y rea-agents@latest inspect-apple-ips Coucou-2026-10-28-123456.ips --format md`
   Ele mostra o tipo da falha, a thread que caiu e as funções em que ela estava.
3. **Um nome de função Swift ilegível** (`$s5Coucou…`): `npx -y rea-agents@latest demangle-swift '$s5Coucou…'`.
4. **As bibliotecas que o app carrega**: descompacte o IPA (é um .zip) e rode
   `npx -y rea-agents@latest trace-dylib-resolution Payload/Coucou.app --format md`.

O CI faz o passo 1 a cada build (o artefato **REA-evidence** traz tudo). Os textos do Hermes ao iniciar ficam também em
**Ajustes → Privacidade e Segurança → Análise e Melhorias** (sysdiagnose) e, com o iPhone no cabo, no app Console do
Mac, filtrando por **Coucou**.
