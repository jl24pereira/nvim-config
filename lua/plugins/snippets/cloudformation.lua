-- =====================================================================
-- Snippets propios de CloudFormation en YAML
-- =====================================================================
-- Solo aparecen en templates de CloudFormation (ver lua/core/cfn.lua).
-- Todos empiezan con "cfn-" para distinguirlos de los de la extensión.
--
-- * Los permisos (cfn-ddb-read, cfn-sqs-send, cfn-secret-read...) se generan
--   desde lua/core/cfn_permisos.lua: para agregar uno, edita ese archivo.
-- * Aquí abajo están las piezas generales: documento de política,
--   statement, condición, rol, políticas de recurso...
--
-- Uso típico: expande cfn-policy-doc (o cfn-inline-policy / cfn-role) y,
-- en la línea vacía que queda debajo de "Statement:", escribe un permiso.

local permisos = ls_tracked_dopackage("core.cfn_permisos")
local snippets = require("core.cfn").snippets_permisos(permisos, "yaml")

local VERSION = '"2012-10-17"'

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

local function politica_administrada(n)
    local base = '!Sub "arn:${AWS::Partition}:iam::aws:policy/'
    return c(n, {
        t(base .. 'service-role/AWSLambdaBasicExecutionRole"'),
        t(base .. 'service-role/AWSLambdaVPCAccessExecutionRole"'),
        t(base .. 'service-role/AWSLambdaSQSQueueExecutionRole"'),
        t(base .. 'service-role/AWSLambdaDynamoDBExecutionRole"'),
        t(base .. 'service-role/AmazonECSTaskExecutionRolePolicy"'),
        sn(nil, { t(base), i(1, "NombreDeLaPolitica"), t('"') }),
    })
end

local function principal(n)
    return c(n, {
        sn(nil, { t("AWS: !GetAtt "), i(1, "MiRol"), t(".Arn") }),
        sn(nil, { t("Service: "), i(1, "lambda.amazonaws.com") }),
        sn(nil, { t('AWS: !Sub "arn:${AWS::Partition}:iam::'), i(1, "123456789012"), t(':root"') }),
    })
end

local opts = { repeat_duplicates = true }

vim.list_extend(snippets, {
    -- Documento de política completo. La clave se elige según dónde va.
    s({ trig = "cfn-policy-doc", name = "Documento de política (PolicyDocument, ResourcePolicy...)" }, fmta([[
<clave>:
  Version: <version>
  Statement:
    - Sid: <sid>
      Effect: <efecto>
      Action:
        - <accion>
      Resource:
        - <recurso>
]], {
        clave = c(1, {
            t("PolicyDocument"),
            t("ResourcePolicy"),
            t("AssumeRolePolicyDocument"),
            t("KeyPolicy"),
        }),
        version = t(VERSION),
        sid = i(2, "MiPermiso"),
        efecto = efecto(3),
        accion = i(4, "servicio:Accion"),
        recurso = i(5, '"*"'),
    })),

    -- Un statement suelto, para agregar a una lista Statement existente.
    s({ trig = "cfn-statement", name = "Statement de política" }, fmta([[
- Sid: <sid>
  Effect: <efecto>
  Action:
    - <accion>
  Resource:
    - <recurso>
]], {
        sid = i(1, "MiPermiso"),
        efecto = efecto(2),
        accion = i(3, "servicio:Accion"),
        recurso = i(4, '"*"'),
    })),

    -- Statement con Principal, para políticas de recurso (secret, cola, bucket...).
    s({ trig = "cfn-statement-principal", name = "Statement con Principal (política de recurso)" }, fmta([[
- Sid: <sid>
  Effect: <efecto>
  Principal:
    <principal>
  Action:
    - <accion>
  Resource: <recurso>
]], {
        sid = i(1, "MiPermiso"),
        efecto = efecto(2),
        principal = principal(3),
        accion = i(4, "servicio:Accion"),
        recurso = i(5, '"*"'),
    })),

    -- Bloque Condition para agregar dentro de un statement.
    s({ trig = "cfn-condition", name = "Condition de un statement" }, fmta([[
Condition:
  <operador>:
    <clave>: <valor>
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
        valor = i(3, "!Ref MiRecurso"),
    })),

    -- Elemento de la lista Policies de un AWS::IAM::Role.
    s({ trig = "cfn-inline-policy", name = "Política en línea de un rol (Policies)" }, fmta([[
- PolicyName: <nombre>
  PolicyDocument:
    Version: <version>
    Statement:
      <fin>
]], {
        nombre = i(1, "MiPolitica"),
        version = t(VERSION),
        fin = i(0),
    })),

    -- Quién puede asumir el rol.
    s({ trig = "cfn-assume-role", name = "AssumeRolePolicyDocument para un servicio" }, fmta([[
AssumeRolePolicyDocument:
  Version: <version>
  Statement:
    - Effect: Allow
      Principal:
        Service: <servicio>
      Action: sts:AssumeRole
]], {
        version = t(VERSION),
        servicio = servicio(1),
    })),

    -- ARN de una política administrada de AWS (para ManagedPolicyArns).
    s({ trig = "cfn-managed-arn", name = "ARN de política administrada de AWS" }, fmta([[
- <arn>
]], {
        arn = politica_administrada(1),
    })),

    -- Rol completo: quién lo asume, política administrada y política en línea.
    s({ trig = "cfn-role", name = "Rol IAM completo" }, fmta([[
<id>:
  Type: AWS::IAM::Role
  Properties:
    AssumeRolePolicyDocument:
      Version: <version>
      Statement:
        - Effect: Allow
          Principal:
            Service: <servicio>
          Action: sts:AssumeRole
    ManagedPolicyArns:
      - <administrada>
    Policies:
      - PolicyName: <politica>
        PolicyDocument:
          Version: <version>
          Statement:
            <fin>
]], {
        id = i(1, "MiRol"),
        version = t(VERSION),
        servicio = servicio(2),
        administrada = politica_administrada(3),
        politica = i(4, "Permisos"),
        fin = i(0),
    }, opts)),

    -- Política administrada propia, asociada a uno o más roles.
    s({ trig = "cfn-managed-policy", name = "Política IAM administrada propia" }, fmta([[
<id>:
  Type: AWS::IAM::ManagedPolicy
  Properties:
    Description: <descripcion>
    Roles:
      - !Ref <rol>
    PolicyDocument:
      Version: <version>
      Statement:
        <fin>
]], {
        id = i(1, "MiPolitica"),
        descripcion = i(2, "Permisos de ..."),
        rol = i(3, "MiRol"),
        version = t(VERSION),
        fin = i(0),
    })),

    -- Política de recurso de un secret: qué rol puede leerlo.
    s({ trig = "cfn-secret-policy", name = "Política de recurso de un secret" }, fmta([[
<id>:
  Type: AWS::SecretsManager::ResourcePolicy
  Properties:
    SecretId: !Ref <secreto>
    BlockPublicPolicy: true
    ResourcePolicy:
      Version: <version>
      Statement:
        - Sid: <sid>
          Effect: Allow
          Principal:
            <principal>
          Action: secretsmanager:GetSecretValue
          Resource: "*"
]], {
        id = i(1, "MiSecretoPolitica"),
        secreto = i(2, "MiSecreto"),
        version = t(VERSION),
        sid = i(3, "PermitirLectura"),
        principal = principal(4),
    })),

    -- Política de una cola para que SNS o EventBridge le envíen mensajes.
    s({ trig = "cfn-sqs-queuepolicy", name = "Política de cola SQS (SNS/EventBridge envían)" }, fmta([[
<id>:
  Type: AWS::SQS::QueuePolicy
  Properties:
    Queues:
      - !Ref <cola>
    PolicyDocument:
      Version: <version>
      Statement:
        - Sid: <sid>
          Effect: Allow
          Principal:
            Service: <servicio>
          Action: sqs:SendMessage
          Resource: !GetAtt <cola>.Arn
          Condition:
            ArnEquals:
              aws:SourceArn: <origen>
]], {
        id = i(1, "MiColaPolitica"),
        cola = i(2, "MiCola"),
        version = t(VERSION),
        sid = i(3, "PermitirEnvio"),
        servicio = c(4, { t("sns.amazonaws.com"), t("events.amazonaws.com"), t("s3.amazonaws.com") }),
        origen = i(5, "!Ref MiTopico"),
    }, opts)),
})

return snippets
