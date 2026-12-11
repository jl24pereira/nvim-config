-- =====================================================================
-- CLOUDFORMATION: detección de templates y snippets
-- =====================================================================
-- Lo usan:
--   * lua/plugins/nvim-lspconfig.lua        -> para conectar cfn_lsp solo a templates
--   * lua/plugins/nvim-cmp.lua              -> para mostrar los snippets solo en templates
--   * lua/plugins/snippets/cloudformation*.lua -> para generar los snippets de permisos
--
-- Los snippets vienen del repo de la extensión de VS Code "AWS CloudFormation
-- Snippets" (towardsthecloud/vscode-cloudformation-snippets), que lazy.nvim
-- descarga desde lua/plugins/cloudformation-snippets.lua.

local M = {}

-- ─────────────────────────────────────────────────────────────────────
-- 1. DETECCIÓN
-- ─────────────────────────────────────────────────────────────────────

-- Devuelve true si el buffer parece un template de CloudFormation/SAM.
-- Revisa las primeras 60 líneas y guarda el resultado hasta que el
-- buffer cambie, porque nvim-cmp lo consulta en cada tecla.
function M.es_template(bufnr)
    bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return false
    end

    local tick = vim.api.nvim_buf_get_changedtick(bufnr)
    local cache = vim.b[bufnr].cfn_cache
    if cache and cache.tick == tick then
        return cache.valor
    end

    local valor = false
    for _, l in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, 60, false)) do
        if l:find("AWSTemplateFormatVersion", 1, true)
            or l:find("AWS::Serverless", 1, true)
            or l:match("[\"']?Type[\"']?%s*:%s*[\"']?AWS::%w+::") then
            valor = true
            break
        end
    end

    vim.b[bufnr].cfn_cache = { tick = tick, valor = valor }
    return valor
end

-- ─────────────────────────────────────────────────────────────────────
-- 2. SNIPPETS
-- ─────────────────────────────────────────────────────────────────────

-- Esqueletos de template: se ofrecen en CUALQUIER yaml/json para poder
-- empezar un template desde un archivo vacío (cfn-template, sam-template...).
local ESQUELETOS = {
    ["CloudFormation-template"] = true,
    ["CloudFormation-template-lite"] = true,
    ["SAM-template"] = true,
}

-- Todo lo demás (recursos, funciones intrínsecas, parámetros...) solo
-- aparece en templates. Se guardan bajo estos "filetypes" de LuaSnip:
local FT_YAML = "cloudformation"
local FT_JSON = "cloudformation_json"

local ARCHIVOS = {
    [FT_YAML] = {
        "yaml-general.json",
        "yaml-intrinsic-functions.json",
        "yaml-condition-functions.json",
        "yaml-parameter-types.json",
        "yaml-cfn-resource-types.json",
        "yaml-sam-resource-types.json",
    },
    [FT_JSON] = {
        "json-general.json",
        "json-cfn-resource-types.json",
    },
}

local function dir_snippets()
    local ok, config = pcall(require, "lazy.core.config")
    local plugin = ok and config.plugins["vscode-cloudformation-snippets"]
    return plugin and (plugin.dir .. "/snippets/") or nil
end

local function leer_json(ruta)
    local f = io.open(ruta, "r")
    if not f then
        return nil
    end
    local contenido = f:read("*a")
    f:close()
    local ok, datos = pcall(vim.json.decode, contenido)
    return ok and datos or nil
end

-- Convierte los snippets de VS Code de un archivo en snippets de LuaSnip.
-- `filtro(nombre)` decide cuáles se incluyen.
local function convertir(ruta, filtro)
    local sp = require("luasnip.nodes.snippetProxy") -- parsea el cuerpo al expandir
    local resultado = {}
    for nombre, def in pairs(leer_json(ruta) or {}) do
        if filtro(nombre) and def.prefix and def.body then
            local cuerpo = type(def.body) == "table" and table.concat(def.body, "\n") or def.body
            local descripcion = def.description
            if type(descripcion) ~= "string" and type(descripcion) ~= "table" then
                descripcion = nombre -- algunas vienen como null
            end
            local prefijos = type(def.prefix) == "table" and def.prefix or { def.prefix }
            for _, prefijo in ipairs(prefijos) do
                table.insert(resultado, sp({ trig = prefijo, name = nombre, dscr = descripcion }, cuerpo))
            end
        end
    end
    return resultado
end

-- Tipo de snippets de CloudFormation para un buffer ("cloudformation",
-- "cloudformation_json") o nil si el buffer no es un template.
local function ft_cfn(bufnr)
    local ft = vim.bo[bufnr].filetype
    if (ft == "yaml" or ft == "json") and M.es_template(bufnr) then
        return ft == "yaml" and FT_YAML or FT_JSON
    end
    return nil
end

local cargados = {}

-- Carga los snippets de CloudFormation la primera vez que se necesitan:
--   * los de la extensión de VS Code (~2,000; leerlos toma un instante, una sola vez);
--   * los tuyos, de lua/plugins/snippets/cloudformation.lua y cloudformation_json.lua.
local function cargar(ft, bufnr)
    if cargados[ft] then
        return
    end
    cargados[ft] = true

    local dir = dir_snippets()
    if dir then
        local snippets = {}
        for _, archivo in ipairs(ARCHIVOS[ft]) do
            vim.list_extend(snippets, convertir(dir .. archivo, function(nombre)
                return not ESQUELETOS[nombre]
            end))
        end
        require("luasnip").add_snippets(ft, snippets)
    end

    -- Hace que el loader de LuaSnip lea tus snippets propios para este tipo,
    -- aunque el archivo se haya convertido en template después de abrirlo.
    require("luasnip.loaders").load_lazy_loaded(bufnr)
end

-- Decide qué snippets ve LuaSnip en el buffer actual: los normales del
-- filetype y, si es un template, también los de CloudFormation.
function M.ft_func()
    local fts = require("luasnip.extras.filetype_functions").from_filetype()
    local bufnr = vim.api.nvim_get_current_buf()
    local ft = ft_cfn(bufnr)
    if ft then
        cargar(ft, bufnr)
        table.insert(fts, ft)
    end
    return fts
end

-- Lo mismo, pero para decidir qué archivos de snippets propios se cargan
-- (lua/plugins/snippets/<tipo>.lua).
function M.load_ft_func(bufnr)
    local fts = require("luasnip.extras.filetype_functions").from_filetype_load(bufnr)
    local ft = ft_cfn(bufnr)
    if ft then
        table.insert(fts, ft)
    end
    return fts
end

-- Llamar una vez desde la config de nvim-cmp/LuaSnip, antes de los loaders.
function M.setup_snippets()
    local ls = require("luasnip")
    ls.setup({ ft_func = M.ft_func, load_ft_func = M.load_ft_func })

    local dir = dir_snippets()
    if not dir then
        return
    end
    local es_esqueleto = function(nombre)
        return ESQUELETOS[nombre] == true
    end
    ls.add_snippets("yaml", convertir(dir .. "yaml-general.json", es_esqueleto))
    ls.add_snippets("json", convertir(dir .. "json-general.json", es_esqueleto))
end

-- ─────────────────────────────────────────────────────────────────────
-- 3. SNIPPETS DE PERMISOS (generados desde lua/core/cfn_permisos.lua)
-- ─────────────────────────────────────────────────────────────────────

-- Los recursos se escriben en cfn_permisos.lua como en YAML:
--   "!GetAtt <id>.Arn", "!Ref <id>", "!Sub ${<id>.Arn}/*", "*" o un ARN fijo.
-- Aquí se traducen al formato de cada tipo de template.
local function recurso_yaml(r)
    local sub = r:match("^!Sub%s+(.+)$")
    if sub then
        return '!Sub "' .. sub .. '"'
    end
    if r:match("^!") then
        return r
    end
    return '"' .. r .. '"'
end

local function recurso_json(r)
    local obj, attr = r:match("^!GetAtt%s+([^%.]+)%.(.+)$")
    if obj then
        return '{ "Fn::GetAtt": ["' .. obj .. '", "' .. attr .. '"] }'
    end
    local ref = r:match("^!Ref%s+(.+)$")
    if ref then
        return '{ "Ref": "' .. ref .. '" }'
    end
    local sub = r:match("^!Sub%s+(.+)$")
    if sub then
        return '{ "Fn::Sub": "' .. sub .. '" }'
    end
    return '"' .. r .. '"'
end

local function lista_json(items, sangria)
    local lineas = {}
    for n, item in ipairs(items) do
        table.insert(lineas, sangria .. item .. (n < #items and "," or ""))
    end
    return lineas
end

-- Devuelve un snippet de LuaSnip por cada permiso. Cada uno inserta UN
-- statement (un elemento de la lista Statement) en el formato pedido.
-- formato: "yaml" o "json".
function M.snippets_permisos(permisos, formato)
    local ls = require("luasnip")
    local fmta = require("luasnip.extras.fmt").fmta
    local resultado = {}

    for _, p in ipairs(permisos) do
        local lineas
        if formato == "yaml" then
            lineas = { "- Sid: <sid>", "  Effect: Allow", "  Action:" }
            for _, a in ipairs(p.acciones) do
                table.insert(lineas, "    - " .. a)
            end
            table.insert(lineas, "  Resource:")
            for _, r in ipairs(p.recursos) do
                table.insert(lineas, "    - " .. recurso_yaml(r))
            end
        else
            local acciones, recursos = {}, {}
            for _, a in ipairs(p.acciones) do
                table.insert(acciones, '"' .. a .. '"')
            end
            for _, r in ipairs(p.recursos) do
                table.insert(recursos, recurso_json(r))
            end
            lineas = { "{", '  "Sid": "<sid>",', '  "Effect": "Allow",', '  "Action": [' }
            vim.list_extend(lineas, lista_json(acciones, "    "))
            vim.list_extend(lineas, { "  ],", '  "Resource": [' })
            vim.list_extend(lineas, lista_json(recursos, "    "))
            vim.list_extend(lineas, { "  ]", "}" })
        end

        local texto = table.concat(lineas, "\n")
        local nodos = {}
        if texto:find("<id>", 1, true) then
            nodos.id = ls.insert_node(1, p.id or "MiRecurso")
            nodos.sid = ls.insert_node(2, p.sid)
        else
            nodos.sid = ls.insert_node(1, p.sid)
        end

        table.insert(resultado, ls.snippet(
            { trig = p.prefijo, name = p.nombre, dscr = p.nombre },
            fmta(texto, nodos, { repeat_duplicates = true })
        ))
    end
    return resultado
end

return M
