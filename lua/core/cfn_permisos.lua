-- =====================================================================
-- CLOUDFORMATION: permisos para los snippets de políticas
-- =====================================================================
-- Cada entrada se convierte en un snippet que inserta UN statement de
-- política (un elemento de la lista `Statement`), en YAML o en JSON según
-- el template. Los genera lua/core/cfn.lua (M.snippets_permisos).
--
-- Para agregar un permiso nuevo, copia una entrada y cambia:
--   prefijo   lo que escribes para que aparezca el snippet (usa "cfn-...")
--   nombre    descripción que se ve en el menú de autocompletado
--   sid       identificador del statement (solo letras y números)
--   id        nombre lógico por defecto del recurso. Se edita al expandir
--             el snippet y se repite en todos los lugares donde va <id>
--   acciones  lista de acciones IAM
--   recursos  lista de recursos, escritos como en YAML:
--               "!GetAtt <id>.Arn"
--               "!Ref <id>"
--               "!Sub ${<id>.Arn}/*"
--               "!Sub arn:${AWS::Partition}:servicio:${AWS::Region}:${AWS::AccountId}:..."
--               "*"
--             En templates JSON se traducen solos a Fn::GetAtt, Ref y Fn::Sub.
--
-- Los cambios se aplican al guardar este archivo (no hace falta reiniciar).

return {
    -- ─── DynamoDB ─────────────────────────────────────────────────────
    {
        prefijo = "cfn-ddb-read",
        nombre = "Permiso: DynamoDB lectura (tabla e índices)",
        sid = "DynamoDBLectura",
        id = "MiTabla",
        acciones = {
            "dynamodb:GetItem",
            "dynamodb:BatchGetItem",
            "dynamodb:Query",
            "dynamodb:Scan",
            "dynamodb:ConditionCheckItem",
            "dynamodb:DescribeTable",
        },
        recursos = { "!GetAtt <id>.Arn", "!Sub ${<id>.Arn}/index/*" },
    },
    {
        prefijo = "cfn-ddb-write",
        nombre = "Permiso: DynamoDB escritura",
        sid = "DynamoDBEscritura",
        id = "MiTabla",
        acciones = {
            "dynamodb:PutItem",
            "dynamodb:UpdateItem",
            "dynamodb:DeleteItem",
            "dynamodb:BatchWriteItem",
            "dynamodb:DescribeTable",
        },
        recursos = { "!GetAtt <id>.Arn" },
    },
    {
        prefijo = "cfn-ddb-crud",
        nombre = "Permiso: DynamoDB lectura y escritura",
        sid = "DynamoDBCrud",
        id = "MiTabla",
        acciones = {
            "dynamodb:GetItem",
            "dynamodb:BatchGetItem",
            "dynamodb:Query",
            "dynamodb:Scan",
            "dynamodb:ConditionCheckItem",
            "dynamodb:PutItem",
            "dynamodb:UpdateItem",
            "dynamodb:DeleteItem",
            "dynamodb:BatchWriteItem",
            "dynamodb:DescribeTable",
        },
        recursos = { "!GetAtt <id>.Arn", "!Sub ${<id>.Arn}/index/*" },
    },
    {
        prefijo = "cfn-ddb-stream",
        nombre = "Permiso: DynamoDB Streams (leer el stream de una tabla)",
        sid = "DynamoDBStream",
        id = "MiTabla",
        acciones = {
            "dynamodb:DescribeStream",
            "dynamodb:GetRecords",
            "dynamodb:GetShardIterator",
            "dynamodb:ListStreams",
        },
        recursos = { "!GetAtt <id>.StreamArn" },
    },

    -- ─── SQS ──────────────────────────────────────────────────────────
    {
        prefijo = "cfn-sqs-send",
        nombre = "Permiso: SQS enviar mensajes",
        sid = "SQSEnviar",
        id = "MiCola",
        acciones = {
            "sqs:SendMessage",
            "sqs:GetQueueAttributes",
            "sqs:GetQueueUrl",
        },
        recursos = { "!GetAtt <id>.Arn" },
    },
    {
        prefijo = "cfn-sqs-consume",
        nombre = "Permiso: SQS recibir y borrar mensajes",
        sid = "SQSConsumir",
        id = "MiCola",
        acciones = {
            "sqs:ReceiveMessage",
            "sqs:DeleteMessage",
            "sqs:ChangeMessageVisibility",
            "sqs:GetQueueAttributes",
            "sqs:GetQueueUrl",
        },
        recursos = { "!GetAtt <id>.Arn" },
    },

    -- ─── Secrets Manager y KMS ────────────────────────────────────────
    {
        -- !Ref de un AWS::SecretsManager::Secret devuelve su ARN
        prefijo = "cfn-secret-read",
        nombre = "Permiso: Secrets Manager leer un secret",
        sid = "SecretLectura",
        id = "MiSecreto",
        acciones = {
            "secretsmanager:GetSecretValue",
            "secretsmanager:DescribeSecret",
        },
        recursos = { "!Ref <id>" },
    },
    {
        prefijo = "cfn-secret-write",
        nombre = "Permiso: Secrets Manager actualizar un secret",
        sid = "SecretEscritura",
        id = "MiSecreto",
        acciones = {
            "secretsmanager:PutSecretValue",
            "secretsmanager:UpdateSecret",
            "secretsmanager:DescribeSecret",
        },
        recursos = { "!Ref <id>" },
    },
    {
        -- Necesario si el secret (o la tabla, cola...) usa una llave KMS propia
        prefijo = "cfn-kms-decrypt",
        nombre = "Permiso: KMS descifrar con una llave propia",
        sid = "KMSDescifrar",
        id = "MiLlaveKms",
        acciones = {
            "kms:Decrypt",
            "kms:DescribeKey",
        },
        recursos = { "!GetAtt <id>.Arn" },
    },

    -- ─── IAM / roles ──────────────────────────────────────────────────
    {
        -- Para servicios que lanzan algo con otro rol (ECS, Step Functions, Lambda...)
        prefijo = "cfn-pass-role",
        nombre = "Permiso: IAM PassRole sobre un rol",
        sid = "PasarRol",
        id = "MiRol",
        acciones = { "iam:PassRole" },
        recursos = { "!GetAtt <id>.Arn" },
    },
    {
        prefijo = "cfn-sts-assume",
        nombre = "Permiso: STS asumir otro rol",
        sid = "AsumirRol",
        id = "MiRol",
        acciones = { "sts:AssumeRole" },
        recursos = { "!GetAtt <id>.Arn" },
    },

    -- ─── Otros comunes ────────────────────────────────────────────────
    {
        prefijo = "cfn-logs-write",
        nombre = "Permiso: CloudWatch Logs escribir en un log group",
        sid = "LogsEscritura",
        id = "/aws/lambda/mi-funcion",
        acciones = {
            "logs:CreateLogGroup",
            "logs:CreateLogStream",
            "logs:PutLogEvents",
        },
        recursos = { "!Sub arn:${AWS::Partition}:logs:${AWS::Region}:${AWS::AccountId}:log-group:<id>:*" },
    },
    {
        prefijo = "cfn-s3-read",
        nombre = "Permiso: S3 leer objetos de un bucket",
        sid = "S3Lectura",
        id = "MiBucket",
        acciones = {
            "s3:GetObject",
            "s3:ListBucket",
        },
        recursos = { "!GetAtt <id>.Arn", "!Sub ${<id>.Arn}/*" },
    },
    {
        prefijo = "cfn-s3-write",
        nombre = "Permiso: S3 escribir y borrar objetos",
        sid = "S3Escritura",
        id = "MiBucket",
        acciones = {
            "s3:PutObject",
            "s3:DeleteObject",
        },
        recursos = { "!Sub ${<id>.Arn}/*" },
    },
    {
        -- !Ref de un AWS::SNS::Topic devuelve su ARN
        prefijo = "cfn-sns-publish",
        nombre = "Permiso: SNS publicar en un tópico",
        sid = "SNSPublicar",
        id = "MiTopico",
        acciones = { "sns:Publish" },
        recursos = { "!Ref <id>" },
    },
}
