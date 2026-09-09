using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Persistence;

/// <summary>
/// PostgreSQL persistence typed-даних персонажа.
/// </summary>
internal sealed class CharacterPersistence(
	NpgsqlDataSource dataSource,
	CharacterCache characterCache,
	PostgreSqlTransaction postgreSqlTransaction) : CharacterRepository
{
	private const string SelectSql = """
		SELECT
			item_instance_id AS ItemInstanceId,
			status AS Status,
			first_name AS FirstName,
			last_name AS LastName,
			gender AS Gender,
			head_blend_shape_first AS HeadBlendShapeFirst,
			head_blend_shape_second AS HeadBlendShapeSecond,
			head_blend_shape_third AS HeadBlendShapeThird,
			head_blend_skin_first AS HeadBlendSkinFirst,
			head_blend_skin_second AS HeadBlendSkinSecond,
			head_blend_skin_third AS HeadBlendSkinThird,
			head_blend_shape_mix AS HeadBlendShapeMix,
			head_blend_skin_mix AS HeadBlendSkinMix,
			head_blend_third_mix AS HeadBlendThirdMix,
			face_nose_width AS FaceNoseWidth,
			face_nose_peak_height AS FaceNosePeakHeight,
			face_nose_peak_length AS FaceNosePeakLength,
			face_nose_bone_height AS FaceNoseBoneHeight,
			face_nose_peak_lowering AS FaceNosePeakLowering,
			face_nose_bone_twist AS FaceNoseBoneTwist,
			face_eyebrow_height AS FaceEyebrowHeight,
			face_eyebrow_depth AS FaceEyebrowDepth,
			face_cheekbone_height AS FaceCheekboneHeight,
			face_cheekbone_width AS FaceCheekboneWidth,
			face_cheeks_width AS FaceCheeksWidth,
			face_eyes AS FaceEyes,
			face_lips AS FaceLips,
			face_jaw_width AS FaceJawWidth,
			face_jaw_height AS FaceJawHeight,
			face_chin_length AS FaceChinLength,
			face_chin_position AS FaceChinPosition,
			face_chin_width AS FaceChinWidth,
			face_chin_shape AS FaceChinShape,
			face_neck_thickness AS FaceNeckThickness,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM characters
		WHERE item_instance_id = @ItemInstanceId;
		""";

	private const string UpsertSql = """
		INSERT INTO characters (
			item_instance_id,
			status,
			first_name,
			last_name,
			gender,
			head_blend_shape_first,
			head_blend_shape_second,
			head_blend_shape_third,
			head_blend_skin_first,
			head_blend_skin_second,
			head_blend_skin_third,
			head_blend_shape_mix,
			head_blend_skin_mix,
			head_blend_third_mix,
			face_nose_width,
			face_nose_peak_height,
			face_nose_peak_length,
			face_nose_bone_height,
			face_nose_peak_lowering,
			face_nose_bone_twist,
			face_eyebrow_height,
			face_eyebrow_depth,
			face_cheekbone_height,
			face_cheekbone_width,
			face_cheeks_width,
			face_eyes,
			face_lips,
			face_jaw_width,
			face_jaw_height,
			face_chin_length,
			face_chin_position,
			face_chin_width,
			face_chin_shape,
			face_neck_thickness,
			created_at,
			updated_at
		)
		VALUES (
			@ItemInstanceId,
			@Status,
			@FirstName,
			@LastName,
			@Gender,
			@HeadBlendShapeFirst,
			@HeadBlendShapeSecond,
			@HeadBlendShapeThird,
			@HeadBlendSkinFirst,
			@HeadBlendSkinSecond,
			@HeadBlendSkinThird,
			@HeadBlendShapeMix,
			@HeadBlendSkinMix,
			@HeadBlendThirdMix,
			@FaceNoseWidth,
			@FaceNosePeakHeight,
			@FaceNosePeakLength,
			@FaceNoseBoneHeight,
			@FaceNosePeakLowering,
			@FaceNoseBoneTwist,
			@FaceEyebrowHeight,
			@FaceEyebrowDepth,
			@FaceCheekboneHeight,
			@FaceCheekboneWidth,
			@FaceCheeksWidth,
			@FaceEyes,
			@FaceLips,
			@FaceJawWidth,
			@FaceJawHeight,
			@FaceChinLength,
			@FaceChinPosition,
			@FaceChinWidth,
			@FaceChinShape,
			@FaceNeckThickness,
			@CreatedAt,
			@UpdatedAt
		)
		ON CONFLICT (item_instance_id) DO UPDATE SET
			status = EXCLUDED.status,
			first_name = EXCLUDED.first_name,
			last_name = EXCLUDED.last_name,
			gender = EXCLUDED.gender,
			head_blend_shape_first = EXCLUDED.head_blend_shape_first,
			head_blend_shape_second = EXCLUDED.head_blend_shape_second,
			head_blend_shape_third = EXCLUDED.head_blend_shape_third,
			head_blend_skin_first = EXCLUDED.head_blend_skin_first,
			head_blend_skin_second = EXCLUDED.head_blend_skin_second,
			head_blend_skin_third = EXCLUDED.head_blend_skin_third,
			head_blend_shape_mix = EXCLUDED.head_blend_shape_mix,
			head_blend_skin_mix = EXCLUDED.head_blend_skin_mix,
			head_blend_third_mix = EXCLUDED.head_blend_third_mix,
			face_nose_width = EXCLUDED.face_nose_width,
			face_nose_peak_height = EXCLUDED.face_nose_peak_height,
			face_nose_peak_length = EXCLUDED.face_nose_peak_length,
			face_nose_bone_height = EXCLUDED.face_nose_bone_height,
			face_nose_peak_lowering = EXCLUDED.face_nose_peak_lowering,
			face_nose_bone_twist = EXCLUDED.face_nose_bone_twist,
			face_eyebrow_height = EXCLUDED.face_eyebrow_height,
			face_eyebrow_depth = EXCLUDED.face_eyebrow_depth,
			face_cheekbone_height = EXCLUDED.face_cheekbone_height,
			face_cheekbone_width = EXCLUDED.face_cheekbone_width,
			face_cheeks_width = EXCLUDED.face_cheeks_width,
			face_eyes = EXCLUDED.face_eyes,
			face_lips = EXCLUDED.face_lips,
			face_jaw_width = EXCLUDED.face_jaw_width,
			face_jaw_height = EXCLUDED.face_jaw_height,
			face_chin_length = EXCLUDED.face_chin_length,
			face_chin_position = EXCLUDED.face_chin_position,
			face_chin_width = EXCLUDED.face_chin_width,
			face_chin_shape = EXCLUDED.face_chin_shape,
			face_neck_thickness = EXCLUDED.face_neck_thickness,
			updated_at = EXCLUDED.updated_at;
		""";

	public override async Task<Character?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		if (postgreSqlTransaction.Connection is null)
		{
			CharacterModel? cachedModel = await characterCache.FindAsync(itemInstanceId, cancellationToken);
			if (cachedModel is not null)
			{
				return cachedModel.ToDomain();
			}
		}

		CharacterModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<CharacterModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<CharacterModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				cancellationToken: cancellationToken));
		}

		if (model is not null && postgreSqlTransaction.Connection is null)
		{
			await characterCache.StoreAsync(model, cancellationToken);
		}

		return model?.ToDomain();
	}

	public override Task<Character> SaveAsync(
		Character character,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(character, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<Character> SaveInTransactionAsync(
		Character character,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження персонажа має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження персонажа має виконуватися в PostgreSQL-транзакції.");
		CharacterModel model = CharacterModel.FromDomain(character);

		_ = await connection.ExecuteAsync(new CommandDefinition(
			UpsertSql,
			model,
			transaction,
			cancellationToken: cancellationToken));

		postgreSqlTransaction.RegisterPostCommit(
			() => characterCache.StoreAsync(model, CancellationToken.None));

		return character;
	}
}
