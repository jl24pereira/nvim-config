-- =====================================================================
-- Snippets propios de CloudFormation en JSON
-- =====================================================================
-- Solo aparecen en templates JSON de CloudFormation (ver lua/core/cfn.lua).
-- Mismos prefijos que en YAML. Los permisos salen de lua/core/cfn_permisos.lua.
-- Después de insertar un snippet, revisa las comas entre elementos.

local permisos = ls_tracked_dopackage("core.cfn_permisos")
local snippets = require("core.cfn").snippets_permisos(permisos, "json")

local function efecto(n)
    return c(n, { t("Allow"), t("Deny") })
end

local function servicio(n)
    return c(n, {
        t("lambda.amazonaws.com"),
        t("ecs-tasks.amazonaws.com"),
        t("states.amazonaws.com"),
        t("events.amazonaws.com"),
        t("scheduler.amazonaws.com"),
        t("apigateway.amazonaws.com"),
        t("ec2.amazonaws.com"),
        t("codebuild.amazonaws.com"),
        i(nil, "servicio.amazonaws.com"),
    })
end

local function principal(n)
    return c(n, {
        sn(nil, { t('"AWS": { "Fn::GetAtt": ["'), i(1, "MiRol"), t('", "Arn"] }') }),
        sn(nil, { t('"Service": "'), i(1, "lambda.amazonaws.com"), t('"') }),
    })
end

vim.list_extend(snippets, {
    s({ trig = "cfn-policy-doc", name = "Documento de política (PolicyDocument, ResourcePolicy...)" }, fmta([[
"<clave>": {
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "<sid>",
      "Effect": "<efecto>",
      "Action": ["<accion>"],
      "Resource": ["<recurso>"]
    }
  ]
}
]], {
        clave = c(1, {
            t("PolicyDocument"),
            t("ResourcePolicy"),
            t("AssumeRolePolicyDocument"),
            t("KeyPolicy"),
        }),
        sid = i(2, "MiPermiso"),
        efecto = efecto(3),
        accion = i(4, "servicio:Accion"),
        recurso = i(5, "*"),
    })),

    s({ trig = "cfn-statement", name = "Statement de política" }, fmta([[
{
  "Sid": "<sid>",
  "Effect": "<efecto>",
  "Action": ["<accion>"],
  "Resource": ["<recurso>"]
}
]], {
        sid = i(1, "MiPermiso"),
        efecto = efecto(2),
        accion = i(3, "servicio:Accion"),
        recurso = i(4, "*"),
    })),

    s({ trig = "cfn-statement-principal", name = "Statement con Principal (política de recurso)" }, fmta([[
{
  "Sid": "<sid>",
  "Effect": "<efecto>",
  "Principal": { <principal> },
  "Action": ["<accion>"],
  "Resource": "<recurso>"
}
]], {
        sid = i(1, "MiPermiso"),
        efecto = efecto(2),
        principal = principal(3),
        accion = i(4, "servicio:Accion"),
        recurso = i(5, "*"),
    })),

    s({ trig = "cfn-condition", name = "Condition de un statement" }, fmta([[
"Condition": {
  "<operador>": {
    "<clave>": <valor>
  }
}
]], {
        operador = c(1, {
            t("StringEquals"),
            t("StringLike"),
            t("ArnEquals"),
            t("ArnLike"),
            t("Bool"),
            t("IpAddress"),
        }),
        clave = i(2, "aws:SourceArn"),
        valor = i(3, '{ "Ref": "MiRecurso" }'),
    })),

    s({ trig = "cfn-inline-policy", name = "Política en línea de un rol (Policies)" }, fmta([[
{
  "PolicyName": "<nombre>",
  "PolicyDocument": {
    "Version": "2012-10-17",
    "Statement": [
      <fin>
    ]
  }
}
]], {
        nombre = i(1, "MiPolitica"),
        fin = i(0),
    })),

    s({ trig = "cfn-assume-role", name = "AssumeRolePolicyDocument para un servicio" }, fmta([[
"AssumeRolePolicyDocument": {
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "Service": "<servicio>" },
      "Action": "sts:AssumeRole"
    }
  ]
}
]], {
        servicio = servicio(1),
    })),
})

return snippets
