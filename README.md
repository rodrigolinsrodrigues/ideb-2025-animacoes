<p align="center">
  <img src="imagens/banner.png" alt="Ideb 2025 — trajetória do Brasil, mapa dos Anos Iniciais e corrida dos estados" width="100%">
</p>

<h1 align="center">Ideb 2025 — as muitas realidades do Brasil</h1>

<p align="center">
  <strong>Um script em R que transforma as planilhas de divulgação do Ideb 2025<br>
  em 15 animações, 1 painel de síntese e uma base pronta para análise.</strong>
</p>

<p align="center">
  <img alt="R" src="https://img.shields.io/badge/R-%E2%89%A5%204.4-276DC3?logo=r&logoColor=white">
  <img alt="Licença MIT" src="https://img.shields.io/badge/c%C3%B3digo-MIT-green">
  <img alt="Dados" src="https://img.shields.io/badge/dados-MEC%2FInep-0B4F6C">
  <img alt="Animações" src="https://img.shields.io/badge/anima%C3%A7%C3%B5es-15-C1440E">
  <img alt="Período" src="https://img.shields.io/badge/2005%E2%80%932025-11%20edi%C3%A7%C3%B5es-6E7681">
</p>

---

O Inep divulgou o Ideb 2025 em planilhas largas, com uma coluna por indicador e por
ano. São dados ricos e difíceis de ler. Este projeto pega esses arquivos como estão,
organiza tudo em formato tidy e produz um conjunto de mapas e gráficos animados que
mostram os últimos vinte anos da educação básica brasileira — do país inteiro até a
escola.

Tudo sai de um único script, [`ideb_2025_animacoes.R`](ideb_2025_animacoes.R).
As animações rodam **uma vez e param no último quadro**, para caber em apresentação,
relatório ou post.

<br>

## Destaques

<table>
<tr>
<td width="50%" valign="top">

<img src="saidas/03_corrida_anos_iniciais.gif" alt="Corrida de barras dos estados nos Anos Iniciais" width="100%">

**A corrida dos estados**<br>
Ceará, Alagoas e Piauí sobem o ranking edição após edição. O Paraná chega a 2025 na
liderança das três etapas.

</td>
<td width="50%" valign="top">

<img src="saidas/05_mapa_anos_iniciais.gif" alt="Mapa animado do Ideb dos Anos Iniciais, 2005 a 2025" width="100%">

**Vinte anos no mapa**<br>
O mapa dos Anos Iniciais escurecendo entre 2005 e 2025. O Nordeste é a região que mais
muda de cor no período.

</td>
</tr>
<tr>
<td width="50%" valign="top">

<img src="saidas/10_bump_ranking_estados.gif" alt="Bump chart das posições dos estados no ranking" width="100%">

**Quem subiu no ranking**<br>
Quatro estados ganharam seis ou mais posições desde 2005 — todos no Nordeste.

</td>
<td width="50%" valign="top">

<img src="saidas/15_distribuicao_escolas.gif" alt="Distribuição do Ideb das escolas públicas" width="100%">

**Escola por escola**<br>
A distribuição inteira de mais de 40 mil escolas públicas se desloca para a direita.
Não é só a média que melhora.

</td>
</tr>
</table>

<br>

## O que os dados mostram

Todos os números abaixo saem das planilhas do Inep e são reproduzidos pelo script.

| | |
|---|---|
| **Recorde nas três etapas** | Anos Iniciais **6,3** · Anos Finais **5,3** · Ensino Médio **4,5** |
| **O avanço é da escola pública** | Nos Anos Iniciais, a rede pública foi de 3,6 (2005) a 6,1 (2025). A privada, de 5,9 a 7,1. A distância caiu de **2,3 para 1,0 ponto**, a menor da série |
| **O chão subiu** | Em 2005, 61% dos municípios tinham Ideb abaixo de 4,0 nos Anos Iniciais da rede pública. Em 2025, praticamente nenhum. O município mediano foi de 3,6 a **6,2** |
| **Nas escolas** | 55% das escolas públicas alcançam Ideb 6 nos Anos Iniciais. Em 2005, era 1% |
| **O maior salto estadual** | Alagoas, nos Anos Iniciais: de 2,5 a 6,4 em vinte anos |
| **Um empate inédito** | O Ceará é a única UF em que a rede pública iguala a privada nos Anos Iniciais: 6,8 contra 6,8 |
| **Menos desigualdade entre UFs** | A diferença entre o melhor e o pior estado nos Anos Iniciais caiu de 2,3 para 1,5 ponto |
| **O gargalo que resiste** | Nenhum estado alcançou a meta do Ensino Médio de 2017 nem a de 2021 |

<br>

## A galeria completa

Clique na miniatura para abrir a animação.

<table>
<tr>
<td align="center" width="33%"><a href="saidas/01_trajetoria_brasil.gif"><img src="imagens/miniaturas/01_trajetoria_brasil.png" width="100%"></a><br><b>01 · Trajetória do Brasil</b><br><sub>As três etapas e as metas do 1º ciclo</sub></td>
<td align="center" width="33%"><a href="saidas/02_motor_do_ideb.gif"><img src="imagens/miniaturas/02_motor_do_ideb.png" width="100%"></a><br><b>02 · O motor do Ideb</b><br><sub>Nota do Saeb × aprovação, com curvas de Ideb constante</sub></td>
<td align="center" width="33%"><a href="saidas/03_corrida_anos_iniciais.gif"><img src="imagens/miniaturas/03_corrida_anos_iniciais.png" width="100%"></a><br><b>03 · Corrida — Anos Iniciais</b><br><sub>As 27 UFs disputando posição</sub></td>
</tr>
<tr>
<td align="center"><a href="saidas/04_corrida_ensino_medio.gif"><img src="imagens/miniaturas/04_corrida_ensino_medio.png" width="100%"></a><br><b>04 · Corrida — Ensino Médio</b><br><sub>A mesma disputa, com valores bem menores</sub></td>
<td align="center"><a href="saidas/05_mapa_anos_iniciais.gif"><img src="imagens/miniaturas/05_mapa_anos_iniciais.png" width="100%"></a><br><b>05 · Mapa — Anos Iniciais</b><br><sub>2005 a 2025, estado por estado</sub></td>
<td align="center"><a href="saidas/06_mapa_anos_finais.gif"><img src="imagens/miniaturas/06_mapa_anos_finais.png" width="100%"></a><br><b>06 · Mapa — Anos Finais</b><br><sub>Avanço mais lento e mais desigual</sub></td>
</tr>
<tr>
<td align="center"><a href="saidas/07_mapa_ensino_medio.gif"><img src="imagens/miniaturas/07_mapa_ensino_medio.png" width="100%"></a><br><b>07 · Mapa — Ensino Médio</b><br><sub>Vinte anos depois, o mapa ainda é claro</sub></td>
<td align="center"><a href="saidas/08_mapa_distancia_da_meta.gif"><img src="imagens/miniaturas/08_mapa_distancia_da_meta.png" width="100%"></a><br><b>08 · Distância até a meta</b><br><sub>Verde bateu, vermelho não. Em 2021 o mapa vira</sub></td>
<td align="center"><a href="saidas/09_trajetorias_por_regiao.gif"><img src="imagens/miniaturas/09_trajetorias_por_regiao.png" width="100%"></a><br><b>09 · Trajetórias por região</b><br><sub>As 27 linhas, destacadas região a região</sub></td>
</tr>
<tr>
<td align="center"><a href="saidas/10_bump_ranking_estados.gif"><img src="imagens/miniaturas/10_bump_ranking_estados.png" width="100%"></a><br><b>10 · Reviravoltas no ranking</b><br><sub>Quem subiu seis ou mais posições</sub></td>
<td align="center"><a href="saidas/11_calor_uf_ano.gif"><img src="imagens/miniaturas/11_calor_uf_ano.png" width="100%"></a><br><b>11 · Mapa de calor UF × ano</b><br><sub>A tabela se preenchendo edição por edição</sub></td>
<td align="center"><a href="saidas/12_publica_x_privada.gif"><img src="imagens/miniaturas/12_publica_x_privada.png" width="100%"></a><br><b>12 · Pública × privada</b><br><sub>O fosso encolhe, mas não fecha</sub></td>
</tr>
<tr>
<td align="center"><a href="saidas/13_mapa_municipios.gif"><img src="imagens/miniaturas/13_mapa_municipios.png" width="100%"></a><br><b>13 · 5.570 municípios</b><br><sub>Uma maré que sobe, cidade por cidade</sub></td>
<td align="center"><a href="saidas/14_distribuicao_municipios.gif"><img src="imagens/miniaturas/14_distribuicao_municipios.png" width="100%"></a><br><b>14 · Distribuição municipal</b><br><sub>A curva de cada região andando para a direita</sub></td>
<td align="center"><a href="saidas/15_distribuicao_escolas.gif"><img src="imagens/miniaturas/15_distribuicao_escolas.png" width="100%"></a><br><b>15 · Distribuição das escolas</b><br><sub>Mais de 40 mil escolas públicas</sub></td>
</tr>
</table>

<p align="center">
  <a href="saidas/16_painel_sintese_2025.png">
    <img src="saidas/16_painel_sintese_2025.png" width="88%" alt="Painel de síntese do Ideb 2025">
  </a><br>
  <b>16 · O retrato de 2025 em uma página</b>
</p>

<br>

## Como rodar

```bash
Rscript ideb_2025_animacoes.R
```

Dentro do R ou do RStudio, abra o arquivo e rode `executa()`.

A primeira execução lê as planilhas, baixa as malhas do IBGE e guarda tudo em `cache/`.
As execuções seguintes aproveitam esse cache. A rodada completa leva de 15 a 20 minutos
em qualidade final; o mapa municipal responde por boa parte disso.

### Rodando só uma parte

O bloco `CFG`, no topo do script, controla tudo — e as duas opções mais usadas também
aceitam variáveis de ambiente, o que evita editar o arquivo:

```bash
set IDEB_FIGURAS=01,05,13 && Rscript ideb_2025_animacoes.R    # só três figuras
set IDEB_QUALIDADE=rascunho && Rscript ideb_2025_animacoes.R  # versão rápida
```

| Opção de `CFG` | Efeito |
|---|---|
| `qualidade` | `"final"` (padrão) ou `"rascunho"` — metade da resolução e menos quadros |
| `figuras` | `"todas"` ou um vetor como `c("01", "05")` |
| `repetir` | `FALSE` (padrão): a animação roda uma vez e congela no último quadro |
| `gerar_mp4` | `TRUE` gera também `.mp4` dos mapas (requer o pacote `av`) |
| `usar_municipios` / `usar_escolas` | desligam os módulos pesados |
| `refazer_cache` | reprocessa as planilhas e rebaixa as malhas |

Além das 16 figuras, há dois passos utilitários: **17** gera cópias abaixo de 5 MB em
`saidas/web/` para publicar em redes sociais, e **18** gera as miniaturas e o banner
usados neste README.

### Pacotes

```r
install.packages(c("readxl", "dplyr", "tidyr", "stringr", "purrr", "tibble",
                   "forcats", "ggplot2", "gganimate", "gifski", "ragg", "sf",
                   "scales", "ggtext", "patchwork", "viridisLite"))
```

Opcionais: `magick` (passos 17 e 18), `readr` (CSV em formato brasileiro) e `av` (`.mp4`).

<br>

## Estrutura do projeto

```
ideb_2025_animacoes.R      o script inteiro, em seções comentadas
README.md                  este arquivo
LICENSE                    MIT para o código; os dados são do Inep

brasil/                    planilha de divulgação do Brasil          (versionada)
regioes_estados/           planilha de UFs e regiões                 (versionada)
municipios/                planilhas municipais            (baixe do Inep, ~56 MB)
escolas/                   planilhas por escola           (baixe do Inep, ~202 MB)

saidas/                    gifs, painel, csv e o texto de divulgação
saidas/web/                cópias leves para redes sociais           (gerado)
imagens/                   banner e miniaturas do README             (gerado)
cache/                     dados processados e malhas do IBGE        (gerado)
```

As planilhas de municípios e escolas não são versionadas por causa do tamanho — há
arquivos de até 56 MB. Baixe-as na
[página do Ideb no Inep](https://www.gov.br/inep/pt-br/areas-de-atuacao/pesquisas-estatisticas-e-indicadores/ideb/resultados)
e coloque cada pasta com o mesmo nome usado acima. Sem elas, 13 das 16 figuras
continuam funcionando; as figuras 13, 14 e 15 são puladas com um aviso.

<br>

## Três armadilhas nos dados do Ideb

Guardo estas aqui porque custaram tempo e não estão documentadas em lugar nenhum.

**1. As planilhas do Inep têm cabeçalhos defeituosos.** Na aba de Anos Finais do Brasil,
a coluna do Ideb 2023 está sem nome. Na aba de Anos Iniciais das UFs, o indicador de
rendimento de 2025 vem rotulado como `VL_INDICADOR_REND_2023`, repetindo o nome do ano
anterior. Ler o arquivo direto com `read_excel()` desalinha os indicadores em silêncio.
O script reconstrói os nomes pela **posição** das colunas (`repara_bloco()` e
`repara_familia()`), que é confiável porque a ordem dos blocos é fixa.

**2. O `tweenr` confunde `"6,3"` com um código de cor.** O motor do `gganimate`
classifica textos como `"6,3"` ou `"82%"` como cores e tenta interpolá-los, o que
transforma o rótulo em algo como `#CD0BBC` no meio da animação. As funções `fmt1()`,
`fmt_sinal()` e `fmt_pct()` inserem um espaço fino invisível no início do rótulo e
resolvem o problema sem mudar o que o leitor vê.

**3. O `geobr` 1.9.1 aponta para URLs que não respondem mais** — o servidor do Ipea
devolve 404. O script usa a API de Malhas Territoriais do IBGE, que entrega GeoJSON,
é rápida e não exige dependência nova. As malhas ficam em `cache/`.

E uma decisão de arquitetura que vale registrar: **os mapas não passam pelo
`gganimate`**. Replicar a geometria dos 5.570 municípios em cada quadro consumiria
vários gigabytes de memória. A função `anima_quadros()` desenha quadro a quadro em PNG
e monta o gif com o `gifski`.

<br>

## Limites da leitura

Coisas que os gráficos não mostram e que mudam a interpretação:

- O Ideb por escola é divulgado **apenas para as redes públicas** nos Anos Iniciais e
  Finais. No Ensino Médio há também escolas privadas e federais no arquivo.
- A planilha de UFs não traz a rede municipal — só Total, Pública, Privada e Estadual.
  No Ensino Médio, nem a Pública.
- Ensino Médio só tem dados municipais e por escola a partir de 2017.
- As metas do 1º ciclo vão até 2021. Não existe meta para 2023 nem para 2025, por isso a
  figura 08 termina em 2021.
- Os valores entre as edições são **interpolados linearmente apenas para suavizar a
  animação**. Os anos de medição aparecem destacados na barra de progresso de cada mapa.
  O contador da figura 13 usa a série interpolada e pode divergir do valor observado em
  cerca de 1 ponto percentual.
- As escalas do Saeb são diferentes entre etapas. Compare trajetórias, não níveis, entre
  Anos Iniciais, Anos Finais e Ensino Médio.
- Boa Esperança do Norte (MT), município recém-criado, aparece nas planilhas mas ainda
  não existe na malha do IBGE — fica de fora do mapa municipal.

<br>

## Dados e créditos

**Dados:** MEC/Inep — planilhas de divulgação do Ideb 2025.
[Portal do Ideb](https://www.gov.br/inep/pt-br/areas-de-atuacao/pesquisas-estatisticas-e-indicadores/ideb) ·
[Nota informativa de 2025](https://download.inep.gov.br/ideb/nota_informativa_ideb_2025.pdf)

**Malhas territoriais:** IBGE, pela API de Malhas Territoriais.

O Ideb combina a nota padronizada do Saeb (**N**, de 0 a 10) e o indicador de rendimento
ligado à aprovação (**P**, de 0 a 1):

> **Ideb = N × P**

Os dois componentes estão na base exportada em `saidas/`, com seis casas decimais — útil
para quem quiser decompor os ganhos entre aprendizagem e fluxo.

<br>

## Licença

O código está sob [licença MIT](LICENSE). Os dados são do Inep e de domínio público. Ao
reutilizar as figuras, cite a fonte como *MEC/Inep — Ideb 2025*.

<br>

## English summary

**Twenty years of Brazilian basic education, animated.** A single R script reads the raw
release spreadsheets of Brazil's national education index (Ideb, published by Inep),
tidies them, and produces 15 animations plus a summary panel covering 2005 to 2025 —
from the country level down to individual schools.

Highlights: Brazil hit record scores in all three stages in 2025; the public-private gap
in early primary years fell from 2.3 to 1.0 points, the narrowest on record; and 55% of
public schools now reach the symbolic mark of 6.0, up from 1% in 2005. Upper secondary
remains the bottleneck — no state met either the 2017 or the 2021 target.

Charts are labelled in Portuguese. The code is MIT-licensed; the data belongs to Inep and
is in the public domain.

---

<p align="center">
  <sub>Feito com R, ggplot2, gganimate e as planilhas públicas do Inep.</sub>
</p>
