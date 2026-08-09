###############################################################################
#                                                                             #
#   IDEB 2025 - AS MUITAS REALIDADES DO BRASIL                                #
#   Gráficos animados e mapas a partir das planilhas de divulgação do Inep    #
#                                                                             #
#   Fonte dos dados: MEC/Inep - Ideb 2025 (planilhas de divulgação)           #
#   Malhas territoriais: API de Malhas do IBGE (servicodados.ibge.gov.br)     #
#                                                                             #
#   Produz 15 animações (.gif) + 1 painel estático (.png) + base tidy (.csv)  #
#                                                                             #
###############################################################################


# =============================================================================
# 0. CONFIGURAÇÃO
# =============================================================================

CFG <- list(

  # Pasta que contém as subpastas brasil/, regioes_estados/, municipios/, escolas/
  # (por padrão, a pasta onde este script está).
  raiz = NULL,

  # "final"    -> alta resolução, muitos quadros (mais lento)
  # "rascunho" -> metade da resolução e menos quadros (rápido, para testar)
  qualidade = "final",

  # "todas" ou um vetor com os números das figuras, ex.: c("01", "05", "13")
  figuras = "todas",

  # Também gerar .mp4 além do .gif (requer o pacote av)
  gerar_mp4 = FALSE,

  # FALSE: a animação roda uma única vez e congela no último quadro.
  # TRUE:  a animação fica em laço infinito.
  repetir = FALSE,

  # Módulos pesados (podem ser desligados para ganhar tempo)
  usar_municipios = TRUE,
  usar_escolas    = TRUE,

  # Recalcular os caches (.rds) mesmo que já existam
  refazer_cache = FALSE
)

# Permite controlar a execução sem editar o arquivo, por exemplo:
#   set IDEB_FIGURAS=01,05 && Rscript ideb_2025_animacoes.R      (Windows)
#   IDEB_QUALIDADE=rascunho Rscript ideb_2025_animacoes.R        (Linux/macOS)
if (nzchar(Sys.getenv("IDEB_FIGURAS")))
  CFG$figuras <- trimws(strsplit(Sys.getenv("IDEB_FIGURAS"), ",")[[1]])
if (nzchar(Sys.getenv("IDEB_QUALIDADE")))
  CFG$qualidade <- Sys.getenv("IDEB_QUALIDADE")


# =============================================================================
# 1. PACOTES
# =============================================================================

pacotes_necessarios <- c(
  "readxl", "dplyr", "tidyr", "stringr", "purrr", "tibble", "forcats",
  "ggplot2", "gganimate", "gifski", "ragg", "sf", "scales", "ggtext",
  "patchwork", "viridisLite"
)

faltando <- pacotes_necessarios[!vapply(pacotes_necessarios, requireNamespace,
                                        logical(1), quietly = TRUE)]
if (length(faltando)) {
  stop("Instale antes de rodar:\n  install.packages(c(\"",
       paste(faltando, collapse = "\", \""), "\"))", call. = FALSE)
}

suppressPackageStartupMessages({
  library(readxl); library(dplyr); library(tidyr); library(stringr)
  library(purrr);  library(tibble); library(forcats)
  library(ggplot2); library(gganimate); library(gifski); library(ragg)
  library(sf); library(scales); library(ggtext); library(patchwork)
})

options(dplyr.summarise.inform = FALSE)
sf::sf_use_s2(FALSE)


# ---- Caminhos ---------------------------------------------------------------

descobre_raiz <- function() {
  if (!is.null(CFG$raiz)) return(normalizePath(CFG$raiz, "/", mustWork = TRUE))
  # 1) pasta do próprio script (quando rodado via Rscript)
  args <- commandArgs(trailingOnly = FALSE)
  arq  <- sub("^--file=", "", args[grepl("^--file=", args)])
  if (length(arq)) {
    d <- dirname(normalizePath(arq[1], "/"))
    if (dir.exists(file.path(d, "regioes_estados"))) return(d)
  }
  # 2) diretório de trabalho
  d <- normalizePath(getwd(), "/")
  if (dir.exists(file.path(d, "regioes_estados"))) return(d)
  stop("Não encontrei a pasta com os dados do Ideb. Defina CFG$raiz manualmente.",
       call. = FALSE)
}

RAIZ    <- descobre_raiz()
SAIDA   <- file.path(RAIZ, "saidas")
CACHE   <- file.path(RAIZ, "cache")
dir.create(SAIDA, showWarnings = FALSE)
dir.create(CACHE, showWarnings = FALSE)

ARQ <- list(
  brasil    = file.path(RAIZ, "brasil/divulgacao_brasil_ideb_2025/divulgacao_brasil_ideb_2025.xlsx"),
  uf        = file.path(RAIZ, "regioes_estados/divulgacao_regioes_ufs_ideb_2025/divulgacao_regioes_ufs_ideb_2025.xlsx"),
  mun_ai    = file.path(RAIZ, "municipios/divulgacao_anos_iniciais_municipios_2025/divulgacao_anos_iniciais_municipios_2025.xlsx"),
  mun_af    = file.path(RAIZ, "municipios/divulgacao_anos_finais_municipios_2025/divulgacao_anos_finais_municipios_2025.xlsx"),
  mun_em    = file.path(RAIZ, "municipios/divulgacao_ensino_medio_municipios_2025/divulgacao_ensino_medio_municipios_2025.xlsx"),
  esc_ai    = file.path(RAIZ, "escolas/divulgacao_anos_iniciais_escolas_2025/divulgacao_anos_iniciais_escolas_2025.xlsx"),
  esc_af    = file.path(RAIZ, "escolas/divulgacao_anos_finais_escolas_2025/divulgacao_anos_finais_escolas_2025.xlsx"),
  esc_em    = file.path(RAIZ, "escolas/divulgacao_ensino_medio_escolas_2025/divulgacao_ensino_medio_escolas_2025.xlsx")
)

msg <- function(...) cat(format(Sys.time(), "[%H:%M:%S] "), ..., "\n", sep = "")


# =============================================================================
# 2. IDENTIDADE VISUAL
# =============================================================================

FONTE <- local({
  preferidas <- c("Segoe UI", "Franklin Gothic Book", "Calibri", "Verdana",
                  "DejaVu Sans", "Arial", "sans")
  disponiveis <- tryCatch(unique(systemfonts::system_fonts()$family),
                          error = function(e) character(0))
  achou <- preferidas[preferidas %in% disponiveis]
  if (length(achou)) achou[1] else "sans"
})
FONTE_NUM <- local({
  disponiveis <- tryCatch(unique(systemfonts::system_fonts()$family),
                          error = function(e) character(0))
  if ("Bahnschrift" %in% disponiveis) "Bahnschrift" else FONTE
})

COR_FUNDO    <- "#FBF9F4"   # papel
COR_TEXTO    <- "#1F2328"
COR_SUAVE    <- "#6E7681"
COR_GRADE    <- "#E6E1D6"
COR_DESTAQUE <- "#C1440E"
COR_NEUTRA   <- "#C7C2B7"

CORES_REGIAO <- c(
  "Norte"        = "#1B9E77",
  "Nordeste"     = "#E1622F",
  "Sudeste"      = "#2E5EAA",
  "Sul"          = "#7B4B94",
  "Centro-Oeste" = "#C99700"
)

CORES_REDE <- c(
  "Pública"   = "#2E5EAA",
  "Privada"   = "#C1440E",
  "Estadual"  = "#1B9E77",
  "Municipal" = "#C99700",
  "Federal"   = "#7B4B94",
  "Total"     = "#1F2328"
)

# Rampa sequencial usada em todos os mapas de nível do Ideb
RAMPA_IDEB <- viridisLite::mako(256, direction = -1, begin = 0.06, end = 0.97)

escala_ideb_fill <- function(limites, titulo = "Ideb") {
  scale_fill_gradientn(
    colours = RAMPA_IDEB, limits = limites, oob = scales::squish,
    breaks = scales::breaks_pretty(5), name = titulo,
    na.value = "#DEDAD1",
    guide = guide_colourbar(ticks.colour = COR_FUNDO, frame.colour = NA)
  )
}

# Formato da barra de cor (largura/altura da chave da legenda)
barra_de_cor <- function(largura = 8, altura = .6) {
  theme(legend.key.width  = unit(largura, "lines"),
        legend.key.height = unit(altura, "lines"),
        legend.title.position = "top")
}

# Cor de texto legível sobre o preenchimento do mapa
cor_sobre_rampa <- function(valor, limites) {
  p <- (valor - limites[1]) / diff(limites)
  p <- pmin(pmax(p, 0), 1)
  ifelse(is.na(p), COR_TEXTO, ifelse(p > 0.55, "#FFFFFF", "#1F2328"))
}

tema_ideb <- function(base = 13, grade = "y") {
  th <- theme_minimal(base_size = base, base_family = FONTE) +
    theme(
      plot.background   = element_rect(fill = COR_FUNDO, colour = NA),
      panel.background  = element_rect(fill = COR_FUNDO, colour = NA),
      plot.title        = element_markdown(family = FONTE, face = "bold", size = base * 1.75,
                                           colour = COR_TEXTO, lineheight = 1.15,
                                           margin = margin(b = 6)),
      plot.subtitle     = element_markdown(family = FONTE, size = base * 1.02,
                                           colour = COR_SUAVE, lineheight = 1.35,
                                           margin = margin(b = 14)),
      plot.caption      = element_markdown(family = FONTE, size = base * 0.72,
                                           colour = COR_SUAVE, hjust = 0,
                                           margin = margin(t = 14), lineheight = 1.3),
      plot.title.position   = "plot",
      plot.caption.position = "plot",
      plot.margin       = margin(22, 26, 16, 22),
      axis.title        = element_text(colour = COR_SUAVE, size = base * 0.85),
      axis.text         = element_text(colour = COR_SUAVE, size = base * 0.85),
      panel.grid.minor  = element_blank(),
      panel.grid.major  = element_line(colour = COR_GRADE, linewidth = 0.35),
      legend.position   = "top",
      legend.justification = "left",
      legend.title      = element_text(colour = COR_SUAVE, size = base * 0.8),
      legend.text       = element_text(colour = COR_TEXTO, size = base * 0.82),
      legend.key.height = unit(.8, "lines"),
      strip.text        = element_text(family = FONTE, face = "bold",
                                       colour = COR_TEXTO, size = base * 0.98,
                                       hjust = 0, margin = margin(b = 5))
    )
  # grade: "y" (só horizontais), "x" (só verticais), "ambas", "nenhuma"
  if (grade == "y") th <- th + theme(panel.grid.major.x = element_blank())
  if (grade == "x") th <- th + theme(panel.grid.major.y = element_blank())
  if (grade == "nenhuma") th <- th + theme(panel.grid.major = element_blank())
  th
}

tema_mapa <- function(base = 13) {
  tema_ideb(base, grade = "nenhuma") +
    theme(axis.title = element_blank(), axis.text = element_blank(),
          panel.grid = element_blank(),
          legend.position = "top", legend.direction = "horizontal") +
    barra_de_cor()
}

CREDITO <- paste0(
  "**Fonte:** MEC/Inep — planilhas de divulgação do Ideb 2025. ",
  "Malhas territoriais: IBGE.<br>",
  "O Ideb combina a nota padronizada do Saeb (N, de 0 a 10) e o indicador de ",
  "rendimento/aprovação (P, de 0 a 1): **Ideb = N × P**."
)


# =============================================================================
# 3. LEITURA E PREPARO DOS DADOS
# =============================================================================

ANOS_IDEB <- c(2005, 2007, 2009, 2011, 2013, 2015, 2017, 2019, 2021, 2023, 2025)
ANOS_META <- c(2007, 2009, 2011, 2013, 2015, 2017, 2019, 2021)

ETAPAS <- c(AI = "Anos Iniciais do Fundamental",
            AF = "Anos Finais do Fundamental",
            EM = "Ensino Médio")

REGIOES <- c("Norte", "Nordeste", "Sudeste", "Sul", "Centro-Oeste")

# Tabela de referência das UFs. O nome usado nas planilhas do Inep é abreviado
# em alguns casos ("R. G. do Norte"), por isso a coluna `nome_inep`.
UFS <- tribble(
  ~code_uf, ~sigla, ~nome_uf,             ~nome_inep,          ~regiao,
  11L, "RO", "Rondônia",           "Rondônia",           "Norte",
  12L, "AC", "Acre",               "Acre",               "Norte",
  13L, "AM", "Amazonas",           "Amazonas",           "Norte",
  14L, "RR", "Roraima",            "Roraima",            "Norte",
  15L, "PA", "Pará",               "Pará",               "Norte",
  16L, "AP", "Amapá",              "Amapá",              "Norte",
  17L, "TO", "Tocantins",          "Tocantins",          "Norte",
  21L, "MA", "Maranhão",           "Maranhão",           "Nordeste",
  22L, "PI", "Piauí",              "Piauí",              "Nordeste",
  23L, "CE", "Ceará",              "Ceará",              "Nordeste",
  24L, "RN", "Rio Grande do Norte","R. G. do Norte",     "Nordeste",
  25L, "PB", "Paraíba",            "Paraíba",            "Nordeste",
  26L, "PE", "Pernambuco",         "Pernambuco",         "Nordeste",
  27L, "AL", "Alagoas",            "Alagoas",            "Nordeste",
  28L, "SE", "Sergipe",            "Sergipe",            "Nordeste",
  29L, "BA", "Bahia",              "Bahia",              "Nordeste",
  31L, "MG", "Minas Gerais",       "Minas Gerais",       "Sudeste",
  32L, "ES", "Espírito Santo",     "Espírito Santo",     "Sudeste",
  33L, "RJ", "Rio de Janeiro",     "Rio de Janeiro",     "Sudeste",
  35L, "SP", "São Paulo",          "São Paulo",          "Sudeste",
  41L, "PR", "Paraná",             "Paraná",             "Sul",
  42L, "SC", "Santa Catarina",     "Santa Catarina",     "Sul",
  43L, "RS", "Rio Grande do Sul",  "R. G. do Sul",       "Sul",
  50L, "MS", "Mato Grosso do Sul", "M. G. do Sul",       "Centro-Oeste",
  51L, "MT", "Mato Grosso",        "Mato Grosso",        "Centro-Oeste",
  52L, "GO", "Goiás",              "Goiás",              "Centro-Oeste",
  53L, "DF", "Distrito Federal",   "Distrito Federal",   "Centro-Oeste"
)


# ---- 3.1 Utilitários de leitura --------------------------------------------

# Converte texto para número tolerando marcadores do Inep ("-", "ND***", "5,7*")
limpa_num <- function(x) {
  x <- as.character(x)
  x <- gsub(",", ".", x, fixed = TRUE)
  x <- gsub("[^0-9.\\-]", "", x)
  x[x %in% c("", ".", "-", "--")] <- NA_character_
  suppressWarnings(as.numeric(x))
}

# As planilhas do Inep trazem os nomes "de máquina" na linha 10, mas com dois
# defeitos recorrentes: (a) uma coluna sem nome (o Ideb 2023 na aba de Anos
# Finais do Brasil) e (b) nomes repetidos (o rendimento de 2025 aparece como
# VL_INDICADOR_REND_2023 na aba de Anos Iniciais das UFs). As funções abaixo
# reconstroem os nomes pela POSIÇÃO, que é confiável.

repara_bloco <- function(nm, prefixo, anos_canon) {
  validos <- which(!is.na(nm))
  if (!length(validos)) return(nm)
  fim_util <- max(validos)
  i <- which(!is.na(nm) & startsWith(nm, prefixo))
  if (!length(i)) return(nm)
  i0 <- min(i); i1 <- i0
  while (i1 + 1L <= fim_util &&
         (is.na(nm[i1 + 1L]) || startsWith(nm[i1 + 1L], prefixo))) i1 <- i1 + 1L
  while (i1 > i0 && is.na(nm[i1])) i1 <- i1 - 1L      # não deixa NA sobrando na ponta
  anos_pres <- as.integer(str_extract(nm[i0:i1], "\\d{4}"))
  anos_pres <- anos_pres[!is.na(anos_pres)]
  if (!length(anos_pres)) return(nm)
  cand <- anos_canon[anos_canon >= min(anos_pres) & anos_canon <= max(anos_pres)]
  if (length(cand) == (i1 - i0 + 1L)) nm[i0:i1] <- paste0(prefixo, "_", cand)
  nm
}

repara_familia <- function(nm, prefixo, anos_canon, molde = "{p}_{a}") {
  i <- which(!is.na(nm) & startsWith(nm, prefixo))
  if (!length(i)) return(nm)
  anos_pres <- as.integer(str_extract(nm[i], "\\d{4}"))
  if (all(is.na(anos_pres))) return(nm)
  cand <- anos_canon[anos_canon >= min(anos_pres, na.rm = TRUE) &
                     anos_canon <= max(anos_pres, na.rm = TRUE)]
  if (length(cand) == length(i)) {
    nm[i] <- vapply(cand, function(a)
      gsub("\\{a\\}", a, gsub("\\{p\\}", prefixo, molde)), character(1))
  }
  nm
}

corrige_nomes <- function(nm) {
  nm <- as.character(nm)
  nm[is.na(nm) | trimws(nm) == ""] <- NA_character_
  nm <- repara_bloco(nm, "VL_OBSERVADO", ANOS_IDEB)
  nm <- repara_bloco(nm, "VL_PROJECAO",  ANOS_META)
  for (fam in c("VL_NOTA_MATEMATICA", "VL_NOTA_PORTUGUES",
                "VL_NOTA_MEDIA", "VL_INDICADOR_REND")) {
    nm <- repara_familia(nm, fam, ANOS_IDEB)
  }
  nm <- repara_familia(nm, "VL_APROVACAO", ANOS_IDEB, molde = "{p}_{a}_SI_4")
  nm[is.na(nm)] <- paste0("descartar_", which(is.na(nm)))
  make.unique(nm, sep = "_dup")
}

# Lê uma aba: a linha 10 vira o cabeçalho; o restante, os dados.
le_aba <- function(caminho, aba = 1) {
  bruto <- suppressMessages(readxl::read_excel(
    caminho, sheet = aba, skip = 9, col_names = FALSE, col_types = "text"))
  nomes <- corrige_nomes(unlist(bruto[1, ], use.names = FALSE))
  dados <- bruto[-1, , drop = FALSE]
  names(dados) <- nomes
  dados
}

# Empilha os indicadores em formato longo (uma linha por chave × ano)
para_longo <- function(df, chaves) {
  df %>%
    select(all_of(chaves),
           matches("^VL_(OBSERVADO|PROJECAO|NOTA_MATEMATICA|NOTA_PORTUGUES|NOTA_MEDIA|INDICADOR_REND)_\\d{4}$"),
           matches("^VL_APROVACAO_\\d{4}_SI_4$")) %>%
    pivot_longer(-all_of(chaves), names_to = "variavel", values_to = "valor") %>%
    mutate(
      ano = as.integer(str_extract(variavel, "\\d{4}")),
      indicador = case_when(
        startsWith(variavel, "VL_OBSERVADO")       ~ "ideb",
        startsWith(variavel, "VL_PROJECAO")        ~ "meta",
        startsWith(variavel, "VL_NOTA_MATEMATICA") ~ "saeb_mat",
        startsWith(variavel, "VL_NOTA_PORTUGUES")  ~ "saeb_por",
        startsWith(variavel, "VL_NOTA_MEDIA")      ~ "nota_n",
        startsWith(variavel, "VL_INDICADOR_REND")  ~ "rend_p",
        startsWith(variavel, "VL_APROVACAO")       ~ "aprovacao",
        TRUE ~ NA_character_),
      valor = limpa_num(valor)) %>%
    filter(!is.na(indicador)) %>%
    select(-variavel) %>%
    pivot_wider(names_from = indicador, values_from = valor)
}

limpa_rede <- function(x) str_squish(str_remove_all(x, "\\(\\d+\\)"))

cacheia <- function(nome, expr) {
  arq <- file.path(CACHE, paste0(nome, ".rds"))
  if (file.exists(arq) && !CFG$refazer_cache) return(readRDS(arq))
  val <- force(expr)
  saveRDS(val, arq, compress = "xz")
  val
}


# ---- 3.2 Brasil, regiões e UFs ---------------------------------------------

msg("Lendo as planilhas do Inep...")

ABAS_BR <- c(AI = "Brasil (Anos Iniciais)", AF = "Brasil (Anos Finais)", EM = "Brasil (EM)")
ABAS_UF <- c(AI = "UF e Regiões (AI)",      AF = "UF e Regiões (AF)",    EM = "UF e Regiões (EM)")

ideb_br <- cacheia("ideb_brasil", {
  imap_dfr(ABAS_BR, function(aba, etapa) {
    d <- le_aba(ARQ$brasil, aba)
    names(d)[1:2] <- c("entidade", "rede")
    d <- filter(d, .data$entidade == "Brasil", !is.na(.data$rede))
    para_longo(d, c("entidade", "rede")) %>% mutate(etapa = etapa, .before = 1)
  }) %>%
    mutate(rede = limpa_rede(rede),
           etapa = factor(etapa, levels = names(ETAPAS)))
})

ideb_terr <- cacheia("ideb_territorios", {
  imap_dfr(ABAS_UF, function(aba, etapa) {
    d <- le_aba(ARQ$uf, aba)
    names(d)[1:2] <- c("entidade", "rede")
    d <- d %>%
      filter(!is.na(entidade), !is.na(rede),
             !str_detect(entidade, "^(Fonte|Nota|\\(|que foram|para maiores|federado|informações|Relatório)"))
    para_longo(d, c("entidade", "rede")) %>% mutate(etapa = etapa, .before = 1)
  }) %>%
    mutate(rede = limpa_rede(rede), entidade = str_squish(entidade),
           etapa = factor(etapa, levels = names(ETAPAS)))
})

# Estados (com sigla, região e código do IBGE)
ideb_uf <- ideb_terr %>%
  filter(!entidade %in% REGIOES) %>%
  inner_join(UFS, by = c("entidade" = "nome_inep")) %>%
  mutate(regiao = factor(regiao, levels = REGIOES)) %>%
  select(etapa, code_uf, sigla, nome_uf, regiao, rede, ano,
         ideb, meta, saeb_mat, saeb_por, nota_n, rend_p, aprovacao)

if (n_distinct(ideb_uf$sigla) != 27)
  warning("Esperava 27 UFs, encontrei ", n_distinct(ideb_uf$sigla),
          ". Verifique a tabela UFS.")

ideb_reg <- ideb_terr %>%
  filter(entidade %in% REGIOES) %>%
  mutate(regiao = factor(entidade, levels = REGIOES)) %>%
  select(etapa, regiao, rede, ano, ideb, meta, saeb_mat, saeb_por, nota_n, rend_p, aprovacao)

msg("  Brasil: ", nrow(ideb_br), " linhas | UFs: ", nrow(ideb_uf),
    " linhas | Regiões: ", nrow(ideb_reg), " linhas")


# ---- 3.3 Municípios ---------------------------------------------------------

le_municipios <- function(caminho, etapa) {
  d <- le_aba(caminho, 1)
  names(d)[1:4] <- c("sigla", "code_mun", "nome_mun", "rede")
  d %>%
    filter(!is.na(code_mun), str_detect(code_mun, "^\\d{7}$")) %>%
    para_longo(c("sigla", "code_mun", "nome_mun", "rede")) %>%
    mutate(etapa = etapa, code_mun = as.numeric(code_mun), .before = 1)
}

ideb_mun <- NULL
if (isTRUE(CFG$usar_municipios)) {
  ideb_mun <- cacheia("ideb_municipios", {
    msg("  lendo municípios (pode levar ~1 min)...")
    bind_rows(
      le_municipios(ARQ$mun_ai, "AI"),
      le_municipios(ARQ$mun_af, "AF"),
      le_municipios(ARQ$mun_em, "EM")
    ) %>%
      mutate(rede = limpa_rede(rede),
             etapa = factor(etapa, levels = names(ETAPAS))) %>%
      left_join(select(UFS, sigla, regiao, nome_uf), by = "sigla") %>%
      mutate(regiao = factor(regiao, levels = REGIOES))
  })
  msg("  Municípios: ", nrow(ideb_mun), " linhas (",
      n_distinct(ideb_mun$code_mun), " municípios)")
}


# ---- 3.4 Escolas ------------------------------------------------------------

le_escolas <- function(caminho, etapa) {
  d <- le_aba(caminho, 1)
  names(d)[1:6] <- c("sigla", "code_mun", "nome_mun", "id_escola", "nome_escola", "rede")
  d %>%
    filter(!is.na(id_escola)) %>%
    select(sigla, rede, matches("^VL_OBSERVADO_\\d{4}$")) %>%
    pivot_longer(-c(sigla, rede), names_to = "v", values_to = "ideb") %>%
    transmute(etapa = etapa, sigla, rede = limpa_rede(rede),
              ano = as.integer(str_extract(v, "\\d{4}")),
              ideb = limpa_num(ideb)) %>%
    filter(!is.na(ideb))
}

ideb_esc <- NULL
if (isTRUE(CFG$usar_escolas)) {
  ideb_esc <- tryCatch(
    cacheia("ideb_escolas", {
      msg("  lendo escolas (arquivos grandes, pode levar alguns minutos)...")
      bind_rows(
        le_escolas(ARQ$esc_ai, "AI"),
        le_escolas(ARQ$esc_af, "AF"),
        le_escolas(ARQ$esc_em, "EM")
      ) %>%
        left_join(select(UFS, sigla, regiao), by = "sigla") %>%
        mutate(regiao = factor(regiao, levels = REGIOES),
               etapa  = factor(etapa, levels = names(ETAPAS)))
    }),
    error = function(e) { msg("  !! falha ao ler escolas: ", conditionMessage(e)); NULL })
  if (!is.null(ideb_esc))
    msg("  Escolas: ", format(nrow(ideb_esc), big.mark = ".", decimal.mark = ","),
        " observações escola-ano")
}


# ---- 3.5 Exporta a base organizada -----------------------------------------

readr_ok <- requireNamespace("readr", quietly = TRUE)
escreve_csv <- function(x, arq) {
  if (readr_ok) readr::write_excel_csv2(x, arq)
  else write.csv2(x, arq, row.names = FALSE, fileEncoding = "UTF-8")
}
escreve_csv(ideb_uf,  file.path(SAIDA, "ideb_2025_estados_tidy.csv"))
escreve_csv(ideb_br,  file.path(SAIDA, "ideb_2025_brasil_tidy.csv"))
escreve_csv(ideb_reg, file.path(SAIDA, "ideb_2025_regioes_tidy.csv"))
if (!is.null(ideb_mun))
  escreve_csv(filter(ideb_mun, rede == "Pública"),
              file.path(SAIDA, "ideb_2025_municipios_publica_tidy.csv"))


# =============================================================================
# 4. MALHAS TERRITORIAIS (IBGE)
# =============================================================================

baixa_malha <- function(nome, intrarregiao, qualidade) {
  destino <- file.path(CACHE, paste0("malha_", nome, ".json"))
  if (!file.exists(destino) || CFG$refazer_cache) {
    url <- paste0("https://servicodados.ibge.gov.br/api/v3/malhas/paises/BR",
                  "?formato=application/vnd.geo+json",
                  "&qualidade=", qualidade, "&intrarregiao=", intrarregiao)
    msg("  baixando malha de ", nome, " no IBGE...")
    utils::download.file(url, destino, mode = "wb", quiet = TRUE)
  }
  sf::st_read(destino, quiet = TRUE) %>% sf::st_make_valid()
}

msg("Preparando malhas territoriais...")

malha_uf <- baixa_malha("uf", "UF", "intermediaria") %>%
  mutate(code_uf = as.integer(codarea)) %>%
  inner_join(UFS, by = "code_uf") %>%
  mutate(regiao = factor(regiao, levels = REGIOES)) %>%
  select(code_uf, sigla, nome_uf, regiao)

# Posições fixas dos rótulos (calculadas uma vez; não "pulam" entre os quadros)
rotulos_uf <- suppressWarnings(
  sf::st_point_on_surface(malha_uf) %>%
    mutate(x = sf::st_coordinates(.)[, 1], y = sf::st_coordinates(.)[, 2]) %>%
    sf::st_drop_geometry() %>%
    select(code_uf, sigla, regiao, x, y)
)
# Empurra para fora os rótulos dos estados pequenos demais para caber na malha
AJUSTES <- tibble::tribble(
  ~sigla, ~dx,  ~dy,
  "RN",  2.4,  1.3,
  "PB",  2.9,  0.5,
  "PE",  3.6,  0.2,
  "AL",  2.8, -0.4,
  "SE",  2.6, -1.0,
  "ES",  2.6, -0.5,
  "RJ",  2.4, -2.0,
  "DF", -3.2, -3.6
)
rotulos_uf <- rotulos_uf %>%
  left_join(AJUSTES, by = "sigla") %>%
  mutate(dx = coalesce(dx, 0), dy = coalesce(dy, 0),
         xr = x + dx, yr = y + dy, guia = dx != 0 | dy != 0)

malha_mun <- NULL
if (isTRUE(CFG$usar_municipios)) {
  malha_mun <- baixa_malha("municipio", "municipio", "minima") %>%
    mutate(code_mun = as.numeric(codarea)) %>%
    select(code_mun)
}

BBOX <- c(xmin = -74.5, xmax = -32.0, ymin = -34.5, ymax = 6.3)


# =============================================================================
# 5. UTILITÁRIOS DE ANIMAÇÃO
# =============================================================================

Q <- switch(CFG$qualidade,
            rascunho = list(escala = 0.55, fps = 12, quadros = 0.45),
            list(escala = 1, fps = 20, quadros = 1))

px <- function(x) max(round(x * Q$escala), 200)
nq <- function(x, minimo = 6) max(round(x * Q$quadros), minimo)

# Grade de quadros: "descansa" nos anos de medição e interpola no meio deles
grade_quadros <- function(anos, espera = 9, entre = 7) {
  anos <- sort(unique(anos))
  q <- numeric(0)
  for (i in seq_along(anos)) {
    q <- c(q, rep(anos[i], espera))
    if (i < length(anos))
      q <- c(q, seq(anos[i], anos[i + 1], length.out = entre + 2)[-c(1, entre + 2)])
  }
  q
}

# Interpola linearmente os indicadores para os anos fracionários da grade.
# Devolve uma linha por chave × valor distinto de ano_q (a grade pode repetir
# anos para "descansar" neles, mas aqui só interessam os valores únicos).
interpola <- function(dados, chaves, colunas, grade) {
  grade <- sort(unique(grade))
  dados %>%
    group_by(across(all_of(chaves))) %>%
    group_modify(function(d, k) {
      out <- tibble(ano_q = grade)
      for (v in colunas) {
        y <- d[[v]]; x <- d$ano; ok <- !is.na(y) & !is.na(x)
        out[[v]] <- if (sum(ok) >= 2) stats::approx(x[ok], y[ok], xout = grade, rule = 2)$y
                    else if (sum(ok) == 1) rep(y[ok][1], length(grade))
                    else NA_real_
      }
      out
    }) %>%
    ungroup()
}

ano_mais_proximo <- function(ano_q, anos) anos[max.col(-abs(outer(ano_q, anos, "-")), "first")]

# ATENÇÃO: o tweenr (motor do gganimate) classifica textos como "6,3" ou "82%"
# como se fossem CÓDIGOS DE COR e os interpola, transformando o rótulo em algo
# como "#CD0BBC". Um espaço fino (U+2009) no início impede essa confusão sem
# alterar visivelmente o rótulo. Use sempre estas funções nos rótulos animados.
ESPACO_FINO <- "\u2009"   # espaço fino, invisível para o leitor

fmt1 <- function(x, digitos = 1) {
  paste0(ESPACO_FINO, formatC(x, format = "f", digits = digitos, decimal.mark = ","))
}
fmt_sinal <- function(x, digitos = 1) {
  paste0(ESPACO_FINO, ifelse(x >= 0, "+", "−"),
         formatC(abs(x), format = "f", digits = digitos, decimal.mark = ","))
}
fmt_pct <- function(x, digitos = 0) {
  paste0(ESPACO_FINO, formatC(x, format = "f", digits = digitos, decimal.mark = ","), "%")
}

salva_mp4 <- function(pngs, arquivo_gif, fps) {
  if (!isTRUE(CFG$gerar_mp4) || !requireNamespace("av", quietly = TRUE)) return(invisible())
  mp4 <- sub("\\.gif$", ".mp4", arquivo_gif)
  try(av::av_encode_video(pngs, output = mp4, framerate = fps, verbose = FALSE), silent = TRUE)
}

# Renderizador manual quadro a quadro (usado nos mapas: não consome memória
# replicando geometrias e permite anotações diferentes em cada quadro)
anima_quadros <- function(f_plot, n, arquivo, largura, altura,
                          res = round(110 * Q$escala), fps = Q$fps) {
  tmp <- file.path(tempdir(), paste0("q_", tools::file_path_sans_ext(basename(arquivo))))
  unlink(tmp, recursive = TRUE); dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  pngs <- file.path(tmp, sprintf("f%04d.png", seq_len(n)))
  for (i in seq_len(n)) {
    ragg::agg_png(pngs[i], width = largura, height = altura, res = res, background = COR_FUNDO)
    print(f_plot(i))
    grDevices::dev.off()
    if (i %% 20 == 0 || i == n) cat("      quadro ", i, "/", n, "\r", sep = "")
  }
  cat("\n")
  # Segura o último quadro por ~1,5 s antes de a animação congelar nele
  pngs <- c(pngs, rep(pngs[n], max(round(fps * 1.5), 1)))
  gifski::gifski(pngs, gif_file = arquivo, width = largura, height = altura,
                 delay = 1 / fps, loop = isTRUE(CFG$repetir), progress = FALSE)
  salva_mp4(pngs, arquivo, fps)
  unlink(tmp, recursive = TRUE)
  invisible(arquivo)
}

# Renderizador via gganimate (usado nos gráficos com interpolação de formas)
anima_gg <- function(p, arquivo, nframes, largura, altura,
                     res = round(110 * Q$escala), fps = Q$fps, fim_pausa = 0) {
  gg <- gganimate::animate(
    p, nframes = nframes, fps = fps, width = largura, height = altura, res = res,
    device = "ragg_png", end_pause = fim_pausa,
    renderer = gganimate::gifski_renderer(arquivo, loop = isTRUE(CFG$repetir)))
  invisible(arquivo)
}

# Rótulos das UFs no mapa: dentro do estado quando cabe, puxados para fora
# (com linha-guia e fundo claro) nos estados pequenos.
camadas_rotulos_uf <- function(dq, cor_dentro = NULL) {
  dentro <- filter(dq, !guia)
  fora   <- filter(dq, guia)
  if (is.null(cor_dentro)) dentro$.cor <- COR_TEXTO else dentro$.cor <- cor_dentro[!dq$guia]
  list(
    geom_segment(data = fora, aes(x = x, y = y, xend = xr, yend = yr),
                 colour = COR_SUAVE, linewidth = .32, inherit.aes = FALSE),
    geom_text(data = dentro, aes(xr, yr, label = sigla, colour = .cor),
              size = 3.5, family = FONTE, fontface = "bold", inherit.aes = FALSE),
    geom_label(data = fora, aes(xr, yr, label = sigla),
               size = 3.2, family = FONTE, fontface = "bold", colour = COR_TEXTO,
               fill = scales::alpha(COR_FUNDO, .88), label.size = 0,
               label.padding = unit(.1, "lines"), label.r = unit(.06, "lines"),
               hjust = 0, inherit.aes = FALSE)
  )
}

# Camada com a barra de progresso temporal usada nos mapas
camada_linha_do_tempo <- function(ano_q, anos, y = -37.2, x0 = -71, x1 = -38) {
  pos <- x0 + (ano_q - min(anos)) / diff(range(anos)) * (x1 - x0)
  marcas <- x0 + (anos - min(anos)) / diff(range(anos)) * (x1 - x0)
  list(
    annotate("segment", x = x0, xend = x1, y = y, yend = y,
             colour = COR_GRADE, linewidth = 1.6, lineend = "round"),
    annotate("point", x = marcas, y = y, colour = COR_GRADE, size = 1.5),
    annotate("segment", x = x0, xend = pos, y = y, yend = y,
             colour = COR_DESTAQUE, linewidth = 1.6, lineend = "round"),
    annotate("point", x = pos, y = y, colour = COR_DESTAQUE, size = 3.4),
    annotate("text", x = x0, y = y - 1.5, label = min(anos), hjust = 0,
             family = FONTE, size = 3, colour = COR_SUAVE),
    annotate("text", x = x1, y = y - 1.5, label = max(anos), hjust = 1,
             family = FONTE, size = 3, colour = COR_SUAVE)
  )
}

FIGURAS <- list()
registra <- function(id, titulo, f) FIGURAS[[id]] <<- list(id = id, titulo = titulo, f = f)


# =============================================================================
# 6. AS FIGURAS
# =============================================================================

# -----------------------------------------------------------------------------
# 01. A trajetória do Brasil nas três etapas, com as metas do 1º ciclo
# -----------------------------------------------------------------------------
registra("01", "Trajetória do Brasil (2005-2025)", function() {

  d <- ideb_br %>%
    filter(rede == "Total") %>%
    mutate(etapa_nome = factor(ETAPAS[as.character(etapa)], levels = ETAPAS))

  ultimos <- d %>% filter(ano == 2025)

  p <- ggplot(d, aes(ano, ideb, colour = etapa_nome, group = etapa_nome)) +
    annotate("rect", xmin = 2019.15, xmax = 2021.85, ymin = 2.9, ymax = 7,
             fill = "#B9AFA0", alpha = .16) +
    annotate("text", x = 2020.5, y = 6.85, label = "pandemia",
             family = FONTE, size = 3.1, colour = COR_SUAVE, fontface = "italic") +
    geom_line(aes(y = meta), linetype = "22", linewidth = .8, alpha = .55) +
    geom_line(linewidth = 1.9, lineend = "round") +
    geom_point(size = 3.4) +
    geom_text(aes(label = fmt1(ideb)), vjust = -1.25, size = 3.6,
              family = FONTE_NUM, fontface = "bold", show.legend = FALSE) +
    scale_colour_manual(values = unname(c(CORES_REGIAO[["Sudeste"]],
                                          CORES_REGIAO[["Norte"]],
                                          COR_DESTAQUE)), name = NULL) +
    scale_x_continuous(breaks = ANOS_IDEB, expand = expansion(mult = c(.02, .10))) +
    scale_y_continuous(limits = c(2.9, 7.1), breaks = 3:7) +
    labs(
      title = "O Brasil bateu seu recorde nas três etapas em 2025",
      subtitle = paste0(
        "Ideb nacional, todas as redes. A linha cheia é o resultado observado; ",
        "a linha pontilhada, a **meta do 1º ciclo** (2007-2021).<br>",
        "Os Anos Iniciais superaram as metas quase sempre. O **Ensino Médio** ",
        "nunca alcançou a sua a partir de 2013."),
      x = NULL, y = "Ideb", caption = CREDITO) +
    tema_ideb(14) +
    theme(legend.position = "top") +
    transition_reveal(ano)

  anima_gg(p, file.path(SAIDA, "01_trajetoria_brasil.gif"),
           nframes = nq(150), largura = px(1280), altura = px(800), fim_pausa = nq(28))
})


# -----------------------------------------------------------------------------
# 02. O motor do Ideb: nota do Saeb (N) x aprovação (P)
# -----------------------------------------------------------------------------
registra("02", "Motor do Ideb: nota x aprovação", function() {

  d <- ideb_uf %>%
    filter(rede == "Total", !is.na(nota_n), !is.na(rend_p)) %>%
    mutate(etapa_nome = factor(ETAPAS[as.character(etapa)], levels = ETAPAS))

  # Cada etapa ocupa uma região bem diferente do plano N × P; por isso cada
  # painel ganha a sua própria janela, calculada a partir dos dados.
  faixas <- d %>%
    group_by(etapa_nome) %>%
    summarise(x0 = min(rend_p) - .012, x1 = min(max(rend_p) + .012, 1.004),
              y0 = min(nota_n) - .22,  y1 = max(nota_n) + .30, .groups = "drop")

  # Curvas de nível onde N × P = Ideb constante, recortadas para cada painel
  isos <- faixas %>%
    tidyr::crossing(alvo = seq(2.5, 8, by = .5)) %>%
    group_by(etapa_nome, alvo) %>%
    reframe(p = seq(x0[1], x1[1], length.out = 90), n = alvo[1] / p,
            y0 = y0[1], y1 = y1[1]) %>%
    filter(n >= y0, n <= y1) %>%
    group_by(etapa_nome, alvo) %>% filter(n() >= 6) %>% ungroup()

  rot_iso <- isos %>% group_by(etapa_nome, alvo) %>%
    slice_max(n, n = 1, with_ties = FALSE) %>% ungroup()

  cantos <- bind_rows(transmute(faixas, etapa_nome, rend_p = x0, nota_n = y0),
                      transmute(faixas, etapa_nome, rend_p = x1, nota_n = y1))

  p <- ggplot(d, aes(rend_p, nota_n)) +
    geom_blank(data = cantos) +
    geom_line(data = isos, aes(p, n, group = alvo),
              colour = COR_GRADE, linewidth = .5, inherit.aes = FALSE) +
    geom_text(data = rot_iso, aes(p, n, label = fmt1(alvo)),
              hjust = -.1, vjust = 1.1, size = 2.9, colour = COR_SUAVE,
              family = FONTE_NUM, inherit.aes = FALSE) +
    geom_point(aes(colour = regiao), size = 6.4, alpha = .92) +
    geom_text(aes(label = sigla), size = 2.6, colour = "white",
              family = FONTE, fontface = "bold") +
    facet_wrap(~etapa_nome, nrow = 1, scales = "free") +
    scale_colour_manual(values = CORES_REGIAO, name = NULL) +
    scale_x_continuous(labels = percent_format(accuracy = 1)) +
    labs(
      title = "De onde vem o Ideb — {closest_state}",
      subtitle = paste0(
        "Cada bolha é uma UF. Na horizontal, o **indicador de rendimento (P)**; ",
        "na vertical, a **nota padronizada do Saeb (N)**.<br>",
        "As curvas cinzas ligam as combinações que dão o mesmo Ideb — o valor ",
        "aparece na ponta de cada curva. Cada painel tem sua própria escala."),
      x = "Indicador de rendimento (P)", y = "Nota padronizada do Saeb (N)",
      caption = CREDITO) +
    tema_ideb(14, grade = "ambas") +
    transition_states(ano, transition_length = 3, state_length = 1, wrap = FALSE) +
    shadow_wake(wake_length = .18, alpha = .16, size = NULL,
                exclude_layer = c(1, 2, 3, 5)) +
    ease_aes("cubic-in-out")

  anima_gg(p, file.path(SAIDA, "02_motor_do_ideb.gif"),
           nframes = nq(170), largura = px(1500), altura = px(830), fim_pausa = nq(30))
})


# -----------------------------------------------------------------------------
# 03 e 04. Corridas de barras entre as 27 UFs
# -----------------------------------------------------------------------------
corrida_de_barras <- function(etapa_sel, arquivo, titulo, limite_y) {

  d <- ideb_uf %>%
    filter(etapa == etapa_sel, rede == "Total", !is.na(ideb)) %>%
    group_by(ano) %>%
    # desempate pela nota do Saeb, para a ordem não "piscar" entre empates
    mutate(posicao = rank(-(ideb + coalesce(nota_n, 0) / 1000), ties.method = "first")) %>%
    ungroup()

  p <- ggplot(d, aes(x = -posicao, group = sigla)) +
    geom_tile(aes(y = ideb / 2, height = ideb, width = .82, fill = regiao),
              colour = NA, alpha = .95) +
    geom_text(aes(y = -.06, label = sigla), hjust = 1, size = 3.9,
              family = FONTE, fontface = "bold", colour = COR_TEXTO) +
    geom_text(aes(y = ideb + .06, label = fmt1(ideb)), hjust = 0, size = 3.7,
              family = FONTE_NUM, fontface = "bold", colour = COR_TEXTO) +
    coord_flip(clip = "off", ylim = c(0, limite_y)) +
    scale_fill_manual(values = CORES_REGIAO, name = NULL) +
    scale_x_continuous(breaks = NULL, expand = expansion(add = c(.9, .9))) +
    scale_y_continuous(breaks = seq(0, limite_y, 1),
                       expand = expansion(mult = c(.12, .06))) +
    labs(title = titulo,
         subtitle = "Ideb de **{closest_state}** — todas as redes, por unidade da federação",
         x = NULL, y = "Ideb", caption = CREDITO) +
    tema_ideb(14, grade = "x") +
    theme(axis.text.y = element_blank(),
          plot.margin = margin(22, 30, 16, 46)) +
    transition_states(ano, transition_length = 4, state_length = 2, wrap = FALSE) +
    ease_aes("cubic-in-out")

  anima_gg(p, file.path(SAIDA, arquivo), nframes = nq(200),
           largura = px(950), altura = px(1180), fim_pausa = nq(34))
}

registra("03", "Corrida de barras — Anos Iniciais", function()
  corrida_de_barras("AI", "03_corrida_anos_iniciais.gif",
                    "A corrida dos estados nos Anos Iniciais", 7.6))

registra("04", "Corrida de barras — Ensino Médio", function()
  corrida_de_barras("EM", "04_corrida_ensino_medio.gif",
                    "A corrida dos estados no Ensino Médio", 5.6))


# -----------------------------------------------------------------------------
# 05, 06 e 07. Mapas animados do Ideb por etapa
# -----------------------------------------------------------------------------
mapa_animado_uf <- function(etapa_sel, arquivo, titulo, limites) {

  base <- ideb_uf %>% filter(etapa == etapa_sel, rede == "Total")
  anos <- sort(unique(base$ano[!is.na(base$ideb)]))
  grade <- grade_quadros(anos, espera = nq(9), entre = nq(7))

  suave <- interpola(base, c("code_uf", "sigla", "regiao"), "ideb", grade) %>%
    left_join(select(rotulos_uf, code_uf, xr, yr, x, y, guia), by = "code_uf")

  brasil <- ideb_br %>% filter(etapa == etapa_sel, rede == "Total")
  brasil_suave <- interpola(mutate(brasil, k = 1), "k", "ideb", grade) %>%
    rename(ideb_br = ideb)

  geo <- select(malha_uf, code_uf)

  desenha <- function(i) {
    aq <- grade[i]
    dq <- filter(suave, ano_q == aq) %>% distinct(code_uf, .keep_all = TRUE)
    mapa <- left_join(geo, dq, by = "code_uf")
    lider <- dq %>% slice_max(ideb, n = 1, with_ties = FALSE)
    lanterna <- dq %>% slice_min(ideb, n = 1, with_ties = FALSE)
    br <- brasil_suave$ideb_br[match(aq, brasil_suave$ano_q)]
    ano_ref <- ano_mais_proximo(aq, anos)

    ggplot(mapa) +
      geom_sf(aes(fill = ideb), colour = COR_FUNDO, linewidth = .28) +
      camadas_rotulos_uf(dq, cor_sobre_rampa(dq$ideb, limites)) +
      scale_colour_identity() +
      escala_ideb_fill(limites, "Ideb") +
      annotate("text", x = -73.8, y = 5.4, label = ano_ref, hjust = 0, vjust = 1,
               family = FONTE_NUM, fontface = "bold", size = 15, colour = "#E2DCD2") +
      annotate("text", x = -73.6, y = -21.5, hjust = 0, family = FONTE, size = 4.2,
               colour = COR_TEXTO, lineheight = 1.35,
               label = paste0("Brasil ", fmt1(br),
                              "\nMaior ", lider$sigla, " ", fmt1(lider$ideb),
                              "\nMenor ", lanterna$sigla, " ", fmt1(lanterna$ideb))) +
      camada_linha_do_tempo(aq, anos) +
      coord_sf(xlim = c(BBOX[["xmin"]], BBOX[["xmax"]]),
               ylim = c(-39.2, BBOX[["ymax"]]), expand = FALSE) +
      labs(title = titulo,
           subtitle = paste0("Ideb de ", ETAPAS[[etapa_sel]], ", todas as redes.<br>",
                             "Os valores entre as edições são interpolados apenas para ",
                             "suavizar a animação."),
           caption = CREDITO) +
      tema_mapa(14)
  }

  anima_quadros(desenha, length(grade), file.path(SAIDA, arquivo),
                largura = px(1020), altura = px(1180))
}

registra("05", "Mapa animado — Anos Iniciais", function()
  mapa_animado_uf("AI", "05_mapa_anos_iniciais.gif",
                  "Vinte anos de Anos Iniciais no mapa do Brasil", c(2.4, 7.2)))

registra("06", "Mapa animado — Anos Finais", function()
  mapa_animado_uf("AF", "06_mapa_anos_finais.gif",
                  "Vinte anos de Anos Finais no mapa do Brasil", c(2.4, 6.2)))

registra("07", "Mapa animado — Ensino Médio", function()
  mapa_animado_uf("EM", "07_mapa_ensino_medio.gif",
                  "Vinte anos de Ensino Médio no mapa do Brasil", c(2.4, 5.4)))


# -----------------------------------------------------------------------------
# 08. Mapa da distância até a meta do 1º ciclo
# -----------------------------------------------------------------------------
registra("08", "Mapa — distância até a meta", function() {

  base <- ideb_uf %>%
    filter(rede == "Total", etapa == "AI", !is.na(meta), !is.na(ideb)) %>%
    mutate(dif = ideb - meta)
  anos <- sort(unique(base$ano))
  grade <- grade_quadros(anos, espera = nq(10), entre = nq(7))

  suave <- interpola(base, c("code_uf", "sigla"), "dif", grade) %>%
    left_join(select(rotulos_uf, code_uf, xr, yr, x, y, guia), by = "code_uf")

  geo <- select(malha_uf, code_uf)
  lim <- c(-1.2, 1.2)

  desenha <- function(i) {
    aq <- grade[i]
    dq <- filter(suave, ano_q == aq) %>% distinct(code_uf, .keep_all = TRUE)
    mapa <- left_join(geo, dq, by = "code_uf")
    ano_ref <- ano_mais_proximo(aq, anos)
    n_ok <- sum(base$dif[base$ano == ano_ref] >= 0)

    ggplot(mapa) +
      geom_sf(aes(fill = dif), colour = COR_FUNDO, linewidth = .28) +
      camadas_rotulos_uf(dq) +
      scale_colour_identity() +
      scale_fill_gradient2(low = "#B2182B", mid = "#F5F0E6", high = "#1B7837",
                           midpoint = 0, limits = lim, oob = scales::squish,
                           name = "Ideb observado − meta",
                           labels = function(x) sprintf("%+.1f", x),
                           guide = guide_colourbar(ticks.colour = COR_FUNDO,
                                                   frame.colour = NA)) +
      annotate("text", x = -73.8, y = 5.4, label = ano_ref, hjust = 0, vjust = 1,
               family = FONTE_NUM, fontface = "bold", size = 15, colour = "#E2DCD2") +
      annotate("text", x = -73.6, y = -21.5, hjust = 0, family = FONTE, size = 4.4,
               colour = COR_TEXTO, lineheight = 1.35,
               label = paste0(n_ok, " de 27 estados\nalcançaram a meta")) +
      camada_linha_do_tempo(aq, anos) +
      coord_sf(xlim = c(BBOX[["xmin"]], BBOX[["xmax"]]),
               ylim = c(-39.2, BBOX[["ymax"]]), expand = FALSE) +
      labs(title = "Quem alcançou a meta pactuada — Anos Iniciais",
           subtitle = paste0("Verde: o estado ficou **acima** da meta do 1º ciclo do Ideb. ",
                             "Vermelho: ficou **abaixo**.<br>As metas foram definidas para ",
                             "cada ente federado de 2007 a 2021."),
           caption = CREDITO) +
      tema_mapa(14)
  }

  anima_quadros(desenha, length(grade), file.path(SAIDA, "08_mapa_distancia_da_meta.gif"),
                largura = px(1020), altura = px(1180))
})


# -----------------------------------------------------------------------------
# 09. Todas as trajetórias estaduais, por região
# -----------------------------------------------------------------------------
registra("09", "Trajetórias estaduais por região", function() {

  d <- ideb_uf %>% filter(etapa == "AI", rede == "Total", !is.na(ideb))
  fundo <- d %>% select(sigla_f = sigla, ano, ideb_f = ideb)   # todas as linhas, em cinza
  fundo <- tidyr::crossing(fundo, regiao = factor(REGIOES, levels = REGIOES))

  # Rotula só o melhor e o pior de cada região, para não empilhar 27 siglas
  ult <- filter(d, ano == 2025) %>% group_by(regiao)
  pontas <- unique(c(slice_max(ult, ideb, n = 1, with_ties = FALSE)$sigla,
                     slice_min(ult, ideb, n = 1, with_ties = FALSE)$sigla))
  rotulados <- filter(d, sigla %in% pontas)

  p <- ggplot(d, aes(ano, ideb)) +
    geom_line(data = fundo, aes(ano, ideb_f, group = sigla_f),
              colour = COR_NEUTRA, linewidth = .38, alpha = .55, inherit.aes = FALSE) +
    geom_line(aes(colour = regiao, group = sigla), linewidth = 1.35, lineend = "round") +
    geom_point(aes(colour = regiao, group = sigla), size = 2.3) +
    geom_text(data = rotulados, aes(label = sigla, colour = regiao, group = sigla),
              hjust = -.35, size = 3.5, family = FONTE, fontface = "bold") +
    facet_wrap(~regiao, nrow = 1) +
    scale_colour_manual(values = CORES_REGIAO, guide = "none") +
    scale_x_continuous(breaks = c(2005, 2011, 2017, 2025),
                       expand = expansion(mult = c(.04, .13))) +
    scale_y_continuous(limits = c(2.3, 7.3), breaks = 3:7) +
    labs(title = "O Nordeste saiu do último lugar e encostou no Sul e no Sudeste",
         subtitle = paste0("Ideb dos Anos Iniciais em cada estado, 2005 a 2025. ",
                           "Em cinza, todas as 27 trajetórias; em cor, as da região do painel.<br>",
                           "Estão rotulados o melhor e o pior resultado de cada região em 2025."),
         x = NULL, y = "Ideb", caption = CREDITO) +
    tema_ideb(14) +
    transition_reveal(ano)

  anima_gg(p, file.path(SAIDA, "09_trajetorias_por_regiao.gif"),
           nframes = nq(150), largura = px(1500), altura = px(720), fim_pausa = nq(30))
})


# -----------------------------------------------------------------------------
# 10. Bump chart: quem subiu e quem desceu no ranking
# -----------------------------------------------------------------------------
registra("10", "Ranking dos estados ao longo do tempo", function() {

  d <- ideb_uf %>%
    filter(etapa == "AI", rede == "Total", !is.na(ideb)) %>%
    group_by(ano) %>%
    mutate(posicao = rank(-(ideb + coalesce(nota_n, 0) / 1000), ties.method = "first")) %>%
    ungroup()

  # Quantas posições cada estado subiu entre a primeira e a última edição
  variacao <- d %>%
    select(sigla, ano, posicao) %>%
    pivot_wider(names_from = ano, values_from = posicao) %>%
    transmute(sigla, salto = .data[["2005"]] - .data[["2025"]])

  cores <- c(CORES_REGIAO, "outros" = COR_NEUTRA)
  d <- d %>%
    left_join(variacao, by = "sigla") %>%
    mutate(grupo = ifelse(coalesce(salto, 0) >= 6, as.character(regiao), "outros"),
           grupo = factor(grupo, levels = c(REGIOES, "outros")))

  p <- ggplot(d, aes(ano, posicao, group = sigla)) +
    geom_line(aes(colour = grupo, linewidth = grupo, alpha = grupo), lineend = "round") +
    geom_point(aes(colour = grupo, alpha = grupo), size = 2.6) +
    geom_text(aes(label = sigla, colour = grupo, alpha = grupo), hjust = -.5,
              size = 3.4, family = FONTE, fontface = "bold") +
    scale_colour_manual(values = cores, guide = "none") +
    scale_linewidth_manual(values = c(rep(1.5, 5), .55), guide = "none") +
    scale_alpha_manual(values = c(rep(1, 5), .5), guide = "none") +
    scale_y_reverse(breaks = c(1, 5, 10, 15, 20, 25, 27),
                    expand = expansion(add = c(1.2, 1.2))) +
    scale_x_continuous(breaks = ANOS_IDEB, expand = expansion(mult = c(.02, .07))) +
    labs(title = "Vinte anos de reviravoltas no ranking dos Anos Iniciais",
         subtitle = paste0("Posição de cada estado entre as 27 UFs. Em cor, os estados que ",
                           "**subiram 6 ou mais posições** desde 2005."),
         x = NULL, y = "Posição no ranking", caption = CREDITO) +
    tema_ideb(14, grade = "x") +
    transition_reveal(ano)

  anima_gg(p, file.path(SAIDA, "10_bump_ranking_estados.gif"),
           nframes = nq(150), largura = px(1350), altura = px(950), fim_pausa = nq(30))
})


# -----------------------------------------------------------------------------
# 11. Mapa de calor UF x ano, revelado edição por edição
# -----------------------------------------------------------------------------
registra("11", "Mapa de calor UF x ano", function() {

  d <- ideb_uf %>%
    filter(rede == "Total", !is.na(ideb)) %>%
    mutate(etapa_nome = factor(ETAPAS[as.character(etapa)], levels = ETAPAS))

  ordem <- d %>% filter(etapa == "AI", ano == 2025) %>% arrange(ideb) %>% pull(sigla)
  d <- mutate(d, sigla = factor(sigla, levels = ordem))

  anos <- sort(unique(d$ano))
  espera <- nq(10)

  desenha <- function(i) {
    k <- min(ceiling(i / espera), length(anos))
    ate <- anos[k]
    dv <- filter(d, ano <= ate)

    ggplot(dv, aes(factor(ano), sigla, fill = ideb)) +
      geom_tile(colour = COR_FUNDO, linewidth = 1.1) +
      geom_text(aes(label = fmt1(ideb), colour = cor_sobre_rampa(ideb, c(2.4, 7.0))),
                size = 2.7, family = FONTE_NUM) +
      scale_colour_identity() +
      escala_ideb_fill(c(2.4, 7.0), "Ideb") +
      facet_wrap(~etapa_nome, nrow = 1) +
      scale_x_discrete(limits = as.character(anos), drop = FALSE) +
      labs(title = "Vinte anos de Ideb, estado por estado",
           subtitle = paste0("Estados ordenados pelo Ideb dos Anos Iniciais em 2025. ",
                             "A tabela é preenchida edição por edição — até **", ate, "**."),
           x = NULL, y = NULL, caption = CREDITO) +
      tema_ideb(13, grade = "nenhuma") +
      barra_de_cor() +
      theme(axis.text.x = element_text(angle = 90, vjust = .5, hjust = 1, size = 8.5),
            axis.text.y = element_text(face = "bold", colour = COR_TEXTO, size = 9),
            panel.grid = element_blank())
  }

  n <- espera * length(anos) + nq(18)
  anima_quadros(desenha, n, file.path(SAIDA, "11_calor_uf_ano.gif"),
                largura = px(1350), altura = px(1050))
})


# -----------------------------------------------------------------------------
# 12. O abismo entre a rede pública e a privada
# -----------------------------------------------------------------------------
registra("12", "Pública x privada, estado a estado", function() {

  d <- ideb_uf %>%
    filter(etapa == "AI", rede %in% c("Pública", "Privada"), !is.na(ideb)) %>%
    select(sigla, regiao, rede, ano, ideb) %>%
    pivot_wider(names_from = rede, values_from = ideb) %>%
    filter(!is.na(Pública), !is.na(Privada)) %>%
    mutate(fosso = Privada - Pública)

  ordem <- d %>% filter(ano == 2025) %>% arrange(fosso) %>% pull(sigla)
  d <- mutate(d, sigla = factor(sigla, levels = ordem))

  p <- ggplot(d, aes(y = sigla)) +
    geom_segment(aes(x = Pública, xend = Privada, yend = sigla),
                 colour = COR_GRADE, linewidth = 2.4, lineend = "round") +
    geom_point(aes(x = Pública), colour = CORES_REDE[["Pública"]], size = 4.2) +
    geom_point(aes(x = Privada), colour = CORES_REDE[["Privada"]], size = 4.2) +
    geom_text(aes(x = pmax(Privada, Pública) + .18, label = fmt_sinal(fosso)),
              hjust = 0, size = 3.2, family = FONTE_NUM, colour = COR_SUAVE) +
    scale_x_continuous(limits = c(1.9, 8.4), breaks = 2:8,
                       expand = expansion(mult = c(.01, .02))) +
    labs(
      title = "<span style='color:#2E5EAA'>Pública</span> e <span style='color:#C1440E'>privada</span>: o fosso encolhe, mas não fecha",
      subtitle = "Ideb dos Anos Iniciais por rede em **{closest_state}**. À direita, a diferença entre as duas redes.",
      x = "Ideb", y = NULL, caption = CREDITO) +
    tema_ideb(14, grade = "x") +
    theme(axis.text.y = element_text(face = "bold", colour = COR_TEXTO, size = 10)) +
    transition_states(ano, transition_length = 4, state_length = 2, wrap = FALSE) +
    ease_aes("cubic-in-out")

  anima_gg(p, file.path(SAIDA, "12_publica_x_privada.gif"),
           nframes = nq(190), largura = px(1080), altura = px(1120), fim_pausa = nq(34))
})


# -----------------------------------------------------------------------------
# 13. O Brasil município a município
# -----------------------------------------------------------------------------
registra("13", "Mapa municipal animado", function() {

  if (is.null(ideb_mun) || is.null(malha_mun)) {
    msg("  (pulada: dados municipais desligados em CFG)"); return(invisible())
  }

  base <- ideb_mun %>%
    filter(etapa == "AI", rede == "Pública", !is.na(ideb)) %>%
    select(code_mun, ano, ideb)
  anos <- sort(unique(base$ano))
  grade <- grade_quadros(anos, espera = nq(6, 3), entre = nq(4, 2))

  suave <- interpola(base, "code_mun", "ideb", grade)
  limites <- c(2.4, 7.6)

  # Resumo por quadro, para as anotações
  resumo <- suave %>% group_by(ano_q) %>%
    summarise(mediana = median(ideb, na.rm = TRUE),
              acima6  = mean(ideb >= 6, na.rm = TRUE), .groups = "drop")

  contorno_uf <- sf::st_geometry(malha_uf)

  desenha <- function(i) {
    aq <- grade[i]
    dq <- filter(suave, ano_q == aq) %>% distinct(code_mun, .keep_all = TRUE)
    mapa <- left_join(malha_mun, dq, by = "code_mun")
    r <- resumo[match(aq, resumo$ano_q), ]
    ano_ref <- ano_mais_proximo(aq, anos)

    ggplot(mapa) +
      geom_sf(aes(fill = ideb), colour = NA) +
      geom_sf(data = contorno_uf, fill = NA, colour = COR_FUNDO, linewidth = .3) +
      escala_ideb_fill(limites, "Ideb da rede pública") +
      annotate("text", x = -73.8, y = 5.4, label = ano_ref, hjust = 0, vjust = 1,
               family = FONTE_NUM, fontface = "bold", size = 15, colour = "#E2DCD2") +
      annotate("text", x = -73.6, y = -21.5, hjust = 0, family = FONTE, size = 4.2,
               colour = COR_TEXTO, lineheight = 1.35,
               label = paste0("Mediana dos municípios ", fmt1(r$mediana),
                              "\nCom Ideb 6 ou mais ", fmt_pct(100 * r$acima6))) +
      camada_linha_do_tempo(aq, anos) +
      coord_sf(xlim = c(BBOX[["xmin"]], BBOX[["xmax"]]),
               ylim = c(-39.2, BBOX[["ymax"]]), expand = FALSE) +
      labs(title = paste0(format(nrow(malha_mun), big.mark = ".", decimal.mark = ","),
                          " municípios, uma maré que sobe"),
           subtitle = paste0("Ideb dos Anos Iniciais da **rede pública** em cada município.<br>",
                             "Em cinza, os municípios sem resultado divulgado na edição."),
           caption = CREDITO) +
      tema_mapa(14)
  }

  anima_quadros(desenha, length(grade), file.path(SAIDA, "13_mapa_municipios.gif"),
                largura = px(1020), altura = px(1180))
})


# -----------------------------------------------------------------------------
# 14. A distribuição dos municípios, região por região
# -----------------------------------------------------------------------------
registra("14", "Distribuição municipal por região", function() {

  if (is.null(ideb_mun)) { msg("  (pulada: dados municipais desligados)"); return(invisible()) }

  base <- ideb_mun %>%
    filter(etapa == "AI", rede == "Pública", !is.na(ideb), !is.na(regiao))

  grade_x <- seq(1.5, 9, length.out = 220)
  dens <- base %>%
    group_by(regiao, ano) %>%
    filter(n() >= 20) %>%
    group_modify(function(d, k) {
      dd <- stats::density(d$ideb, from = min(grade_x), to = max(grade_x),
                           n = length(grade_x), adjust = 1.15)
      tibble(x = dd$x, y = dd$y)
    }) %>% ungroup()

  medianas <- base %>% group_by(regiao, ano) %>%
    summarise(m = median(ideb), .groups = "drop") %>%
    left_join(dens %>% group_by(regiao, ano) %>% summarise(topo = max(y), .groups = "drop"),
              by = c("regiao", "ano"))

  p <- ggplot(dens, aes(x, y)) +
    geom_area(aes(fill = regiao), alpha = .22, position = "identity") +
    geom_line(aes(colour = regiao), linewidth = 1.5, lineend = "round") +
    geom_vline(data = medianas, aes(xintercept = m, colour = regiao),
               linetype = "22", linewidth = .7, show.legend = FALSE) +
    geom_text(data = medianas, aes(x = m, y = topo, label = fmt1(m), colour = regiao),
              hjust = -.15, vjust = -.4, size = 3.6, family = FONTE_NUM,
              fontface = "bold", show.legend = FALSE) +
    facet_wrap(~regiao, nrow = 1) +
    scale_fill_manual(values = CORES_REGIAO, guide = "none") +
    scale_colour_manual(values = CORES_REGIAO, guide = "none") +
    scale_x_continuous(limits = c(1.8, 8.6), breaks = 2:8) +
    scale_y_continuous(expand = expansion(mult = c(.02, .16))) +
    coord_cartesian(clip = "off") +
    labs(title = "A curva do Brasil inteiro se desloca para a direita — {closest_state}",
         subtitle = paste0("Distribuição do Ideb dos Anos Iniciais da rede pública entre os ",
                           "municípios de cada região.<br>A linha pontilhada marca a **mediana** ",
                           "da região no ano."),
         x = "Ideb do município", y = NULL, caption = CREDITO) +
    tema_ideb(14, grade = "x") +
    theme(axis.text.y = element_blank(), plot.margin = margin(22, 26, 26, 22)) +
    transition_states(ano, transition_length = 3, state_length = 2, wrap = FALSE) +
    ease_aes("cubic-in-out")

  anima_gg(p, file.path(SAIDA, "14_distribuicao_municipios.gif"),
           nframes = nq(190), largura = px(1500), altura = px(720), fim_pausa = nq(34))
})


# -----------------------------------------------------------------------------
# 15. Escola por escola: como a distribuição mudou
# -----------------------------------------------------------------------------
registra("15", "Distribuição das escolas por rede", function() {

  if (is.null(ideb_esc)) { msg("  (pulada: dados de escolas indisponíveis)"); return(invisible()) }

  # O Inep divulga o Ideb por escola apenas para as redes públicas.
  base <- ideb_esc %>%
    filter(etapa == "AI", rede %in% c("Estadual", "Municipal"), !is.na(ideb)) %>%
    mutate(rede = factor(rede, levels = c("Municipal", "Estadual")))

  grade_x <- seq(1, 10, length.out = 260)
  dens <- base %>%
    group_by(rede, ano) %>% filter(n() >= 50) %>%
    group_modify(function(d, k) {
      dd <- stats::density(d$ideb, from = min(grade_x), to = max(grade_x),
                           n = length(grade_x), adjust = 1.1)
      tibble(x = dd$x, y = dd$y)
    }) %>% ungroup()

  # Bloco de números no canto vazio da esquerda, uma linha por rede
  topo_ano <- dens %>% group_by(ano) %>% summarise(ymax = max(y), .groups = "drop")
  resumo <- base %>%
    group_by(rede, ano) %>%
    summarise(m = median(ideb), n = n(), acima6 = mean(ideb >= 6), .groups = "drop") %>%
    left_join(topo_ano, by = "ano") %>%
    mutate(ypos = ymax * ifelse(rede == "Municipal", 1.00, 0.88))

  total_escolas <- base %>% filter(ano == 2025) %>% nrow()

  p <- ggplot(dens, aes(x, y, group = rede)) +
    annotate("segment", x = 6, xend = 6, y = 0, yend = Inf,
             colour = COR_GRADE, linewidth = 1.4) +
    annotate("text", x = 6, y = Inf, label = "Ideb 6", hjust = 1.12, vjust = 1.6,
             family = FONTE, size = 3.4, colour = COR_SUAVE) +
    geom_area(aes(fill = rede), alpha = .25, position = "identity") +
    geom_line(aes(colour = rede), linewidth = 1.7, lineend = "round") +
    geom_vline(data = resumo, aes(xintercept = m, colour = rede),
               linetype = "22", linewidth = .8, show.legend = FALSE) +
    geom_text(data = resumo,
              aes(x = 1.3, y = ypos, colour = rede,
                  label = paste0(rede, "  —  mediana", fmt1(m), "  —  ",
                                 fmt_pct(100 * acima6), " com Ideb 6 ou mais")),
              hjust = 0, vjust = 1, size = 3.9, family = FONTE, fontface = "bold",
              show.legend = FALSE) +
    scale_fill_manual(values = CORES_REDE, name = NULL) +
    scale_colour_manual(values = CORES_REDE, name = NULL) +
    scale_x_continuous(limits = c(1.2, 9.8), breaks = 1:9) +
    scale_y_continuous(expand = expansion(mult = c(.02, .10))) +
    labs(title = "Escola por escola: a distribuição inteira anda para a direita",
         subtitle = paste0(
           "Ideb dos Anos Iniciais em cada escola pública do país em **{closest_state}** ",
           "(", format(total_escolas, big.mark = ".", decimal.mark = ","),
           " escolas em 2025).<br>",
           "O Inep divulga o resultado por escola apenas para as redes públicas."),
         x = "Ideb da escola", y = NULL, caption = CREDITO) +
    tema_ideb(14, grade = "x") +
    theme(axis.text.y = element_blank()) +
    transition_states(ano, transition_length = 3, state_length = 2, wrap = FALSE) +
    ease_aes("cubic-in-out")

  anima_gg(p, file.path(SAIDA, "15_distribuicao_escolas.gif"),
           nframes = nq(190), largura = px(1400), altura = px(840), fim_pausa = nq(34))
})


# -----------------------------------------------------------------------------
# 16. Painel estático de síntese de 2025
# -----------------------------------------------------------------------------
registra("16", "Painel de síntese 2025 (PNG)", function() {

  d25 <- ideb_uf %>% filter(rede == "Total", ano %in% c(2023, 2025)) %>%
    select(etapa, sigla, regiao, ano, ideb) %>%
    pivot_wider(names_from = ano, values_from = ideb, names_prefix = "a") %>%
    mutate(delta = a2025 - a2023)

  g1 <- d25 %>% filter(etapa == "AI") %>%
    ggplot(aes(reorder(sigla, a2025), a2025, fill = regiao)) +
    geom_col(width = .78) +
    geom_text(aes(label = fmt1(a2025)), hjust = -.18, size = 3.1,
              family = FONTE_NUM, colour = COR_SUAVE) +
    coord_flip(ylim = c(0, 7.9)) +
    scale_fill_manual(values = CORES_REGIAO, name = NULL) +
    labs(title = "Anos Iniciais em 2025", x = NULL, y = NULL) +
    tema_ideb(12, grade = "x") +
    theme(legend.position = "none",
          axis.text.y = element_text(face = "bold", colour = COR_TEXTO))

  g2 <- d25 %>% filter(etapa == "EM") %>%
    ggplot(aes(reorder(sigla, a2025), a2025, fill = regiao)) +
    geom_col(width = .78) +
    geom_text(aes(label = fmt1(a2025)), hjust = -.18, size = 3.1,
              family = FONTE_NUM, colour = COR_SUAVE) +
    coord_flip(ylim = c(0, 5.9)) +
    scale_fill_manual(values = CORES_REGIAO, name = NULL) +
    labs(title = "Ensino Médio em 2025", x = NULL, y = NULL) +
    tema_ideb(12, grade = "x") +
    theme(legend.position = "none",
          axis.text.y = element_text(face = "bold", colour = COR_TEXTO))

  g3 <- ideb_br %>% filter(rede == "Total") %>%
    mutate(etapa_nome = factor(ETAPAS[as.character(etapa)], levels = ETAPAS)) %>%
    ggplot(aes(ano, ideb, colour = etapa_nome)) +
    geom_line(linewidth = 1.6, lineend = "round") + geom_point(size = 2.4) +
    geom_text(data = ~filter(.x, ano == 2025), aes(label = fmt1(ideb)),
              hjust = -.4, size = 3.6, family = FONTE_NUM, fontface = "bold") +
    scale_colour_manual(values = unname(c(CORES_REGIAO[["Sudeste"]],
                                          CORES_REGIAO[["Norte"]], COR_DESTAQUE)),
                        name = NULL) +
    scale_x_continuous(breaks = c(2005, 2011, 2017, 2025),
                       expand = expansion(mult = c(.03, .10))) +
    labs(title = "Brasil, 2005 a 2025", x = NULL, y = "Ideb") +
    tema_ideb(12)

  g4 <- d25 %>% filter(etapa == "AI") %>%
    ggplot(aes(reorder(sigla, delta), delta, fill = regiao)) +
    geom_col(width = .78) +
    geom_text(aes(label = fmt_sinal(delta)), hjust = -.14, size = 3,
              family = FONTE_NUM, colour = COR_SUAVE) +
    coord_flip(ylim = c(0, .62)) +
    scale_fill_manual(values = CORES_REGIAO, name = NULL) +
    labs(title = "Ganho de 2023 para 2025 (Anos Iniciais)", x = NULL, y = NULL) +
    tema_ideb(12, grade = "x") +
    theme(legend.position = "bottom",
          axis.text.y = element_text(face = "bold", colour = COR_TEXTO))

  painel <- (g1 | g2) / (g3 | g4) +
    plot_annotation(
      title = "Ideb 2025: o retrato do país em uma página",
      subtitle = paste0("Resultados por unidade da federação, todas as redes. ",
                        "As cores indicam a região."),
      caption = CREDITO,
      theme = tema_ideb(15))

  ggsave(file.path(SAIDA, "16_painel_sintese_2025.png"), painel,
         width = 15, height = 13, dpi = 170, device = ragg::agg_png, bg = COR_FUNDO)
  invisible(file.path(SAIDA, "16_painel_sintese_2025.png"))
})


# -----------------------------------------------------------------------------
# 17. Cópias leves para redes sociais
# -----------------------------------------------------------------------------
registra("17", "Versões leves para redes sociais (saidas/web)", function() {

  if (!requireNamespace("magick", quietly = TRUE)) {
    msg("  (pulada: instale o pacote magick para gerar as versões leves)")
    return(invisible())
  }
  destino <- file.path(SAIDA, "web")
  dir.create(destino, showWarnings = FALSE)
  limite_mb <- 5      # acima disso o LinkedIn costuma recusar o gif

  # O gifski comprime muito melhor que o ImageMagick, então os quadros são
  # extraídos, reduzidos e remontados com o próprio gifski.
  for (a in list.files(SAIDA, pattern = "\\.gif$", full.names = TRUE)) {
    saida_web <- file.path(destino, basename(a))
    mb <- file.info(a)$size / 1024^2
    if (mb <= limite_mb) {
      file.copy(a, saida_web, overwrite = TRUE)
      msg(sprintf("   %-34s %5.1f MB  (já está no tamanho, apenas copiado)",
                  basename(a), mb))
      next
    }
    im   <- magick::image_read(a)
    info <- magick::image_info(im)
    n_q  <- length(im)

    # O tamanho de um gif cai quase proporcionalmente ao número de quadros e
    # bem menos que proporcionalmente aos pixels. Por isso a redução é repartida:
    # primeiro descartam-se quadros, depois reduz-se a resolução.
    alvo  <- (limite_mb / mb) * 0.88
    passo <- max(1, ceiling(1 / sqrt(alvo)))
    esc   <- min(1, sqrt(alvo * passo))
    idx   <- unique(c(seq(1, n_q, by = passo), n_q))   # preserva o último quadro
    nl    <- round(info$width[1]  * esc)
    na_   <- round(info$height[1] * esc)

    im <- im[idx]
    if (esc < 1) im <- magick::image_resize(im, paste0(nl, "x", na_))

    tmp <- file.path(tempdir(), "web_quadros")
    unlink(tmp, recursive = TRUE); dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
    pngs <- file.path(tmp, sprintf("f%04d.png", seq_along(im)))
    for (k in seq_along(im)) magick::image_write(im[k], pngs[k], format = "png")
    rm(im); gc(verbose = FALSE)

    gifski::gifski(pngs, gif_file = saida_web, width = nl, height = na_,
                   delay = passo / Q$fps,   # mantém a duração original
                   loop = isTRUE(CFG$repetir), progress = FALSE)
    unlink(tmp, recursive = TRUE)
    msg(sprintf("   %-34s %5.1f MB -> %5.1f MB  (%d x %d px, %d de %d quadros)",
                basename(a), mb, file.info(saida_web)$size / 1024^2,
                nl, na_, length(idx), n_q))
  }
  invisible(destino)
})


# -----------------------------------------------------------------------------
# 18. Imagens para o README do repositório
# -----------------------------------------------------------------------------
registra("18", "Imagens do README (imagens/)", function() {

  if (!requireNamespace("magick", quietly = TRUE)) {
    msg("  (pulada: instale o pacote magick para gerar as imagens do README)")
    return(invisible())
  }
  dir_img <- file.path(RAIZ, "imagens")
  dir_min <- file.path(dir_img, "miniaturas")
  dir.create(dir_min, recursive = TRUE, showWarnings = FALSE)

  ultimo_quadro <- function(arquivo, largura) {
    im <- magick::image_read(arquivo)
    magick::image_resize(im[length(im)], paste0(largura, "x"))
  }

  # Miniaturas: o último quadro de cada animação, que é sempre o retrato de 2025
  for (a in list.files(SAIDA, pattern = "\\.gif$", full.names = TRUE)) {
    destino <- file.path(dir_min, sub("\\.gif$", ".png", basename(a)))
    magick::image_write(ultimo_quadro(a, 680), destino, format = "png")
  }
  msg("   ", length(list.files(dir_min)), " miniaturas em imagens/miniaturas")

  # Banner: três peças lado a lado, na mesma altura, sobre o fundo do tema
  pecas <- c("01_trajetoria_brasil.gif", "05_mapa_anos_iniciais.gif",
             "03_corrida_anos_iniciais.gif")
  pecas <- pecas[file.exists(file.path(SAIDA, pecas))]
  if (length(pecas) >= 2) {
    altura <- 620
    ims <- lapply(pecas, function(f) {
      im <- magick::image_read(file.path(SAIDA, f))
      im <- magick::image_resize(im[length(im)], paste0("x", altura))
      magick::image_border(im, COR_FUNDO, "14x0")
    })
    banner <- magick::image_append(do.call(c, ims))
    banner <- magick::image_border(banner, COR_FUNDO, "26x26")
    banner <- magick::image_resize(banner, "1600x")
    magick::image_write(banner, file.path(dir_img, "banner.png"), format = "png")
    info <- magick::image_info(banner)
    msg(sprintf("   banner.png  %d x %d px", info$width[1], info$height[1]))
  }
  invisible(dir_img)
})


# =============================================================================
# 7. EXECUÇÃO
# =============================================================================

executa <- function(quais = CFG$figuras) {
  ids <- names(FIGURAS)
  if (!identical(quais, "todas")) ids <- ids[ids %in% quais]
  msg("Gerando ", length(ids), " figura(s) em ", SAIDA)
  cat("\n")
  for (id in ids) {
    fig <- FIGURAS[[id]]
    msg("[", id, "] ", fig$titulo)
    t0 <- Sys.time()
    r <- tryCatch(fig$f(), error = function(e) {
      msg("   !! ERRO: ", conditionMessage(e)); NULL })
    msg("   concluída em ",
        round(as.numeric(difftime(Sys.time(), t0, units = "s")), 1), "s")
    cat("\n")
  }
  msg("Pronto. Arquivos em: ", SAIDA)
  print(tibble(arquivo = list.files(SAIDA)))
}

if (!interactive() || identical(Sys.getenv("IDEB_AUTORUN"), "1")) executa()
