-- Snippets de la extensión de VS Code "AWS CloudFormation Snippets"
-- (https://github.com/towardsthecloud/vscode-cloudformation-snippets).
--
-- lazy = true y sin eventos: lazy.nvim lo descarga y lo actualiza, pero NUNCA
-- lo carga en el runtimepath. Si se cargara, el loader de VS Code de LuaSnip
-- (el mismo de friendly-snippets) metería sus ~2,000 snippets en TODOS los
-- archivos yaml y json. En su lugar, lua/core/cfn.lua lee los archivos y los
-- muestra solo en templates de CloudFormation.
return {
    "towardsthecloud/vscode-cloudformation-snippets",
    lazy = true,
}
