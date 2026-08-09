# Texto para o LinkedIn — Ideb 2025

## Versão principal

Saiu o Ideb 2025, e o Brasil bateu recorde nas três etapas ao mesmo tempo: 6,3 nos Anos Iniciais, 5,3 nos Anos Finais e 4,5 no Ensino Médio.

Peguei as planilhas do Inep e montei alguns gráficos animados para enxergar o que está por trás desses números. Três coisas me chamaram a atenção.

**1. O avanço é da escola pública.**
Nos Anos Iniciais, a rede pública saiu de 3,6 em 2005 para 6,1 em 2025. A rede privada foi de 5,9 para 7,1 no mesmo período. A distância entre elas, que era de 2,3 pontos, caiu para 1,0 — a menor de toda a série histórica.

**2. O chão subiu, não só o teto.**
Em 2005, 61% dos municípios brasileiros tinham Ideb abaixo de 4,0 nos Anos Iniciais da rede pública. Em 2025, praticamente nenhum está nessa faixa. O município mediano saiu de 3,6 para 6,2, e 64% deles já alcançam 6,0 ou mais. Entre as escolas, são 42.432 unidades públicas avaliadas: 55% delas chegaram a 6,0, contra 1% em 2005.

**3. O Nordeste é a história do período.**
A mediana municipal da região saiu de 2,7 para 5,6 — o maior salto do país. Alagoas teve o maior ganho estadual dos Anos Iniciais em vinte anos: de 2,5 para 6,4. O Ceará é hoje a única unidade da federação em que a rede pública empata com a privada nesta etapa: 6,8 contra 6,8.

**E o que ainda incomoda:**
o Ensino Médio. Mesmo com o recorde de 4,5, é a etapa que ficou mais longe das metas do 1º ciclo do Ideb — nenhum estado alcançou a meta de 2017 nem a de 2021. Enquanto uma criança dos Anos Iniciais estuda em um país com Ideb 6,3, o jovem do Ensino Médio segue em um país com Ideb 4,5.

Fiz o script em R, com mapas e gráficos animados de 2005 a 2025, para deixar essas comparações visíveis. Se você trabalha com dados educacionais e quiser trocar uma ideia sobre a análise, é só chamar.

Fonte: MEC/Inep — planilhas de divulgação do Ideb 2025. Malhas territoriais do IBGE.

#Ideb #Educação #EducaçãoBásica #Inep #DadosAbertos #PolíticasPúblicas #CiênciaDeDados #RStats

---

## Versão curta (para quem prefere posts mais enxutos)

O Ideb 2025 trouxe recorde nas três etapas: 6,3 nos Anos Iniciais, 5,3 nos Anos Finais e 4,5 no Ensino Médio.

Três números que resumem os últimos vinte anos:

• A rede pública saiu de 3,6 para 6,1 nos Anos Iniciais. A distância para a rede privada caiu de 2,3 para 1,0 ponto, a menor da série.

• Em 2005, 61% dos municípios tinham Ideb abaixo de 4,0 nesta etapa. Hoje, 64% deles estão em 6,0 ou mais.

• O Nordeste teve o maior salto: a mediana municipal foi de 2,7 para 5,6. Alagoas lidera o ganho estadual, de 2,5 para 6,4.

O ponto que ainda preocupa é o Ensino Médio: nenhum estado alcançou as metas de 2017 e de 2021.

Montei um conjunto de mapas e gráficos animados em R com os dados do Inep para tornar essas comparações visíveis. Comento os detalhes nos comentários.

Fonte: MEC/Inep — Ideb 2025.

#Ideb #Educação #Inep #DadosAbertos #RStats

---

## Legendas sugeridas para cada animação

Se for publicar em carrossel ou em posts separados, estas legendas funcionam bem como primeira linha de cada peça.

| Arquivo | Legenda |
|---|---|
| `01_trajetoria_brasil.gif` | Vinte anos de Ideb em um gráfico. As três etapas subiram, mas o Ensino Médio nunca alcançou a meta pactuada a partir de 2013. |
| `02_motor_do_ideb.gif` | O Ideb é o produto de duas coisas: a nota do Saeb e a aprovação. Veja para onde cada estado se moveu nesse plano desde 2005. |
| `03_corrida_anos_iniciais.gif` | A corrida dos estados nos Anos Iniciais. Repare em Ceará, Piauí e Alagoas subindo o ranking ano após ano. |
| `04_corrida_ensino_medio.gif` | A mesma corrida no Ensino Médio: as posições mudam menos e os valores sobem devagar. |
| `05_mapa_anos_iniciais.gif` | O mapa dos Anos Iniciais escurecendo de 2005 a 2025. O Nordeste é a região que mais muda de cor. |
| `06_mapa_anos_finais.gif` | Anos Finais: o avanço existe, mas é mais lento e mais desigual entre os estados. |
| `07_mapa_ensino_medio.gif` | Ensino Médio: vinte anos depois, o mapa ainda é claro demais. |
| `08_mapa_distancia_da_meta.gif` | Verde é quem bateu a meta do 1º ciclo do Ideb; vermelho é quem ficou abaixo. Em 2021, o mapa muda de cor. |
| `09_trajetorias_por_regiao.gif` | Todas as 27 trajetórias estaduais, região por região. O Nordeste sai do último lugar e encosta no Sul e no Sudeste. |
| `10_bump_ranking_estados.gif` | Quem subiu no ranking em vinte anos: Ceará, Alagoas, Piauí e Paraíba ganharam seis ou mais posições. |
| `11_calor_uf_ano.gif` | Vinte anos de Ideb, estado por estado e etapa por etapa, preenchidos edição a edição. |
| `12_publica_x_privada.gif` | A distância entre a rede pública e a privada em cada estado. No Ceará, ela chegou a zero em 2025. |
| `13_mapa_municipios.gif` | 5.570 municípios, uma maré que sobe. A mediana municipal saiu de 3,6 para 6,2 nos Anos Iniciais da rede pública. |
| `14_distribuicao_municipios.gif` | A distribuição inteira se desloca para a direita, em todas as regiões. Não é só a média que melhora. |
| `15_distribuicao_escolas.gif` | Escola por escola: 55% das escolas públicas já alcançam Ideb 6 nos Anos Iniciais. Em 2005, era 1%. |
| `16_painel_sintese_2025.png` | O retrato de 2025 em uma página: onde está cada estado nos Anos Iniciais e no Ensino Médio. |
