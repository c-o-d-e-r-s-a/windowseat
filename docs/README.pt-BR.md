# WindowSeat

[English](../README.md) · [Español](README.es.md) · **Português (Brasil)** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> Tradução automática, aguardando revisão de uma pessoa nativa. A versão em inglês ([README.md](../README.md)) é a original.

**Uma vista nova toda vez.**

O WindowSeat dá à sua área de trabalho do Windows um papel de parede em movimento (um vídeo curto em loop, como um trem passando ao pôr do sol ou neve caindo sobre um lago) e troca para você automaticamente. Cada papel de parede aparece uma vez antes de qualquer repetição.

> **Status: desenvolvimento concluído.** A versão 1 está disponível na [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) e na [página de versões](../../../releases). A versão do winget aguarda análise.

---

## O que você precisa

- Um computador com **Windows 10 ou Windows 11**
- Conexão com a internet **somente durante a instalação**. Depois disso, tudo funciona offline.

O WindowSeat usa o aplicativo gratuito [Lively Wallpaper](https://github.com/rocksdanister/lively) para reproduzir os vídeos. Se você não o tem, o WindowSeat abre a página dele na [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) para você instalá-lo.

## Instalar

Escolha uma forma. As três são gratuitas e dão o mesmo aplicativo.

- **Microsoft Store** (a mais fácil): abra o WindowSeat na [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) e clique em **Obter**.
- **winget**: abra o Terminal e digite `winget install SaadAgaria.WindowSeat`. *(Aguardando análise. Ainda não está disponível.)*
- **Download**: baixe o **`Windowseat-Setup.exe`** na [página de versões](../../../releases) e clique duas vezes nele.
  - Se o Windows disser *"O Windows protegeu o computador"*, clique em **Mais informações** e depois em **Executar assim mesmo**. Essa mensagem aparece para aplicativos novos que ainda não são muito conhecidos. Você pode ler todo o código do WindowSeat nesta página.

Você não precisa de senha de administrador.

Na primeira vez que você abre o WindowSeat, uma tela de boas-vindas pergunta duas coisas:

1. **Quando o papel de parede deve mudar?**
2. **Baixar o pacote inicial de papéis de parede?** É uma coleção gratuita de papéis de parede de domínio público (o tamanho aparece ao lado da caixa). A caixa começa desmarcada: marque-a se quiser esses papéis de parede. Se quiser usar só seus próprios vídeos, deixe-a vazia.

Clique em **Começar** e o seu primeiro papel de parede aparece.

## O aplicativo WindowSeat

Abra o **WindowSeat** no menu Iniciar. Tudo fica em um só lugar:

- **Papéis de parede**: veja todos os papéis de parede da sua pasta, visualize cada um e aplique agora o que você gostar.
- **Configurações**: escolha quando e como os papéis de parede mudam.
- **Encontrar mais papéis de parede**: bons sites e minhas próprias recomendações.
- **Sobre**: versão, créditos e licença.

Você não precisa deixar o aplicativo aberto. Os papéis de parede continuam mudando depois que você o fecha.

## Escolha quando ele muda

No aplicativo, vá em **Configurações** e escolha uma opção:

| Opção | O que acontece |
|---|---|
| **Quando eu acordo ou desbloqueio o computador** *(padrão)* | Um papel de parede novo quando você liga, reativa ou desbloqueia o computador |
| **Uma vez por dia** | Um papel de parede novo por dia |
| **A cada poucas horas** | Você escolhe quantas horas |
| **Somente quando eu ligar o computador** | Um papel de parede novo só depois de entrar no Windows |
| **Nunca (eu mesmo troco)** | Use **Trocar papel de parede agora** quando quiser |

Para parar as trocas automáticas por um tempo, escolha **Nunca (eu mesmo troco)**. Quando quiser que elas voltem, escolha sua opção de sempre e clique em **Salvar**.

## Adicionar ou remover papéis de parede

- **Adicionar os seus:** clique em **Abrir minha pasta de papéis de parede** no aplicativo e coloque arquivos de vídeo (`.mp4`, `.webm`) nela. O WindowSeat os encontra automaticamente.
- **Remover um:** apague-o dessa pasta.
- **Remover todos os papéis de parede iniciais:** apague a pasta **Starter pack**.
- **Obter os papéis de parede iniciais depois:** clique em **Baixar papéis de parede iniciais** na página Papéis de parede do aplicativo.

## Encontre mais papéis de parede

Abra **Encontrar mais papéis de parede** no aplicativo ou abra estas páginas (em inglês):

- [Melhores sites de papéis de parede](wallpaper-sites.md): bons lugares para baixar papéis de parede animados e como se manter seguro ao fazer isso.
- [Minhas recomendações](my-recommendations.md): meus papéis de parede animados favoritos, cada um com link para a página onde você pode baixá-lo.

Baixe um vídeo e coloque na sua pasta de papéis de parede. É só isso.

## Troque agora mesmo

- Clique em **Trocar papel de parede agora** no aplicativo ou no menu Iniciar, ou
- pressione **Ctrl + Alt + W**.

## Acessibilidade

- Você pode usar todo o WindowSeat com o teclado.
- Funciona com o Narrador do Windows e outros leitores de tela. Foi testado apenas com o Narrador.
- Segue o alto contraste do Windows e aceita idiomas escritos da direita para a esquerda. O árabe foi o testado.
- Tem 13 idiomas.
- A visualização do vídeo serve só para olhar. Tudo o que ela mostra pode ser feito pela lista e pelos botões.
- Pressione **Ctrl + Alt + W** de qualquer lugar para trocar o papel de parede.

## Desinstalar

Abra **Configurações → Aplicativos → Aplicativos instalados** do Windows, encontre **WindowSeat** e clique em **Desinstalar**. O WindowSeat remove tudo o que adicionou. O Lively Wallpaper continua instalado; você pode removê-lo do mesmo jeito, se quiser.

## Sua privacidade

- O WindowSeat **nunca se conecta à internet por conta própria**. Não tem contas, anúncios, rastreamento nem verificação de atualizações.
- Ele só fica online em um caso, e somente se você concordar: para baixar o pacote inicial de papéis de parede da página do projeto no GitHub.
- Clicar em **Obter Lively Wallpaper** abre a página do Lively na Microsoft Store no navegador. O WindowSeat não instala o Lively para você.
- O pacote inicial é verificado por uma impressão digital (SHA256) antes de ser extraído. Se ela não coincidir exatamente, o pacote é apagado, então você só recebe os arquivos que publicamos.
- Seus papéis de parede e configurações ficam no seu computador.
- Ele roda somente com a sua conta de usuário, nunca como administrador.
- Se você instalar pela Microsoft Store ou pelo winget, eles podem atualizar o WindowSeat para você. Quem faz isso é a Store ou o winget, não o WindowSeat.
- O Lively Wallpaper é outro aplicativo, com sua própria verificação de atualizações. Veja [a página do Lively](https://github.com/rocksdanister/lively) para detalhes.

## Perguntas

**Deixa meu computador lento ou gasta bateria?**
O Lively pausa o vídeo quando um jogo ou aplicativo em tela cheia está aberto, e você pode fazê-lo pausar na bateria nas configurações do Lively. O WindowSeat em si só roda por cerca de um segundo quando troca o papel de parede. O aplicativo só roda enquanto você o mantém aberto.

**Tenho duas telas. O que acontece?**
Você pode mostrar o mesmo papel de parede em todas as telas ou um diferente em cada uma (em Configurações).

**Posso usar minhas próprias fotos?**
Sim. Imagens e GIFs também funcionam, desde que o Lively consiga reproduzi-los.

## Contribuir

Traduções, sugestões de papéis de parede e relatos de erros são bem-vindos. Veja [CONTRIBUTING.md](../CONTRIBUTING.md) (em inglês). A forma mais fácil de ajudar é revisar a tradução do seu próprio idioma.

## Créditos

- Feito por **Saad Agaria**.
- Reprodução de papéis de parede por [Lively Wallpaper](https://github.com/rocksdanister/lively), de rocksdanister.
- Todos os papéis de parede do pacote inicial são de domínio público. O autor e a fonte de cada um estão em [`packs/starter/pack.csv`](../packs/starter/pack.csv) e em `credits.txt` na sua pasta Starter pack.
- Os papéis de parede das páginas de recomendações pertencem aos seus criadores e não estão incluídos no WindowSeat.

## Licença

O código do WindowSeat é distribuído sob a [Licença Apache 2.0](../LICENSE). Veja [NOTICE](../NOTICE) para os créditos.
