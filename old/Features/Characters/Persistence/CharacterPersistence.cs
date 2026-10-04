using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

/// <summary>
/// Зберігає дані персонажа в PostgreSQL разом з ідентичністю його предмета.
/// </summary>
internal sealed class CharacterPersistence(
	NpgsqlDataSource dataSource,
	CharacterCache characterCache,
	InventoryItemRepository inventoryItemRepository,
	PostgreSqlTransaction postgreSqlTransaction) : CharacterRepository
{
	private const string SelectSql = """
		SELECT
			item_instance_id AS ItemInstanceId,
			status AS Status,
			first_name AS FirstName,
			last_name AS LastName,
			gender AS Gender,
			position_x AS PositionX,
			position_y AS PositionY,
			position_z AS PositionZ,
			position_heading AS PositionHeading,
			eye_color_id AS EyeColorId,
			chest_hair_style_id AS ChestHairStyleId,
			chest_hair_color_id AS ChestHairColorId,
			chest_hair_opacity AS ChestHairOpacity,
			ageing_style_id AS AgeingStyleId,
			ageing_opacity AS AgeingOpacity,
			blemish_style_id AS BlemishStyleId,
			blemish_opacity AS BlemishOpacity,
			complexion_style_id AS ComplexionStyleId,
			complexion_opacity AS ComplexionOpacity,
			sun_damage_style_id AS SunDamageStyleId,
			sun_damage_opacity AS SunDamageOpacity,
			mole_style_id AS MoleStyleId,
			mole_opacity AS MoleOpacity,
			body_blemish_style_id AS BodyBlemishStyleId,
			body_blemish_opacity AS BodyBlemishOpacity,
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
		WHERE item_instance_id = @ItemInstanceId
		""";

	private const string SelectForUpdateSql = SelectSql + "\nFOR UPDATE;";

	private const string UpsertSql = """
		INSERT INTO characters (
			item_instance_id,
			status,
			first_name,
			last_name,
			gender,
			position_x,
			position_y,
			position_z,
			position_heading,
			eye_color_id,
			chest_hair_style_id,
			chest_hair_color_id,
			chest_hair_opacity,
			ageing_style_id,
			ageing_opacity,
			blemish_style_id,
			blemish_opacity,
			complexion_style_id,
			complexion_opacity,
			sun_damage_style_id,
			sun_damage_opacity,
			mole_style_id,
			mole_opacity,
			body_blemish_style_id,
			body_blemish_opacity,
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
			@PositionX,
			@PositionY,
			@PositionZ,
			@PositionHeading,
			@EyeColorId,
			@ChestHairStyleId,
			@ChestHairColorId,
			@ChestHairOpacity,
			@AgeingStyleId,
			@AgeingOpacity,
			@BlemishStyleId,
			@BlemishOpacity,
			@ComplexionStyleId,
			@ComplexionOpacity,
			@SunDamageStyleId,
			@SunDamageOpacity,
			@MoleStyleId,
			@MoleOpacity,
			@BodyBlemishStyleId,
			@BodyBlemishOpacity,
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
			position_x = EXCLUDED.position_x,
			position_y = EXCLUDED.position_y,
			position_z = EXCLUDED.position_z,
			position_heading = EXCLUDED.position_heading,
			eye_color_id = EXCLUDED.eye_color_id,
			chest_hair_style_id = EXCLUDED.chest_hair_style_id,
			chest_hair_color_id = EXCLUDED.chest_hair_color_id,
			chest_hair_opacity = EXCLUDED.chest_hair_opacity,
			ageing_style_id = EXCLUDED.ageing_style_id,
			ageing_opacity = EXCLUDED.ageing_opacity,
			blemish_style_id = EXCLUDED.blemish_style_id,
			blemish_opacity = EXCLUDED.blemish_opacity,
			complexion_style_id = EXCLUDED.complexion_style_id,
			complexion_opacity = EXCLUDED.complexion_opacity,
			sun_damage_style_id = EXCLUDED.sun_damage_style_id,
			sun_damage_opacity = EXCLUDED.sun_damage_opacity,
			mole_style_id = EXCLUDED.mole_style_id,
			mole_opacity = EXCLUDED.mole_opacity,
			body_blemish_style_id = EXCLUDED.body_blemish_style_id,
			body_blemish_opacity = EXCLUDED.body_blemish_opacity,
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

	public override async Task<Character> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		if (postgreSqlTransaction.Connection is null)
		{
			CharacterModel? cachedModel = await characterCache.FindAsync(itemInstanceId, cancellationToken);
			if (cachedModel is not null)
			{
				InventoryItem cachedItem = await inventoryItemRepository.GetAsync(itemInstanceId, cancellationToken);
				return cachedModel.ToDomain(cachedItem);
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

		if (model is null)
		{
			throw new CharacterRequiredException();
		}

		InventoryItem item = await inventoryItemRepository.GetAsync(itemInstanceId, cancellationToken);
		return model.ToDomain(item);
	}

	public override async Task<Character> GetForUpdateAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Пошук персонажа з блокуванням має виконуватися в PostgreSQL-транзакції.");

		CharacterModel? model = await connection.QuerySingleOrDefaultAsync<CharacterModel>(new CommandDefinition(
			SelectForUpdateSql,
			new { ItemInstanceId = itemInstanceId.Value },
			postgreSqlTransaction.Transaction,
			cancellationToken: cancellationToken)) ?? throw new CharacterRequiredException();
		InventoryItem item = await inventoryItemRepository.GetForUpdateAsync(
			itemInstanceId,
			cancellationToken);
		return model.ToDomain(item);
	}

	public override async Task<Character> SaveAsync(
		Character character,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		CharacterModel model = CharacterModel.FromDomain(character);

		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			_ = await transactionConnection.ExecuteAsync(new CommandDefinition(
				UpsertSql,
				model,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));

			postgreSqlTransaction.RegisterPostCommit(
				() => characterCache.StoreAsync(model, CancellationToken.None));
			return character;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		_ = await connection.ExecuteAsync(new CommandDefinition(
			UpsertSql,
			model,
			cancellationToken: cancellationToken));

		await characterCache.StoreAsync(model, cancellationToken);

		return character;
	}
}
