using System.Text.Json;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

/// <summary>
/// PostgreSQL-збереження даних персонажа за ідентифікатором предмета.
/// </summary>
internal sealed class CharacterPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	JsonSerializerOptions serializerOptions,
	ILensRepository lensRepository,
	IClothingBackpackRepository backpackRepository,
	IClothingOutfitRepository outfitRepository,
	IClothingRepository clothingRepository)
	: InventoryPersistenceBase(dataSource, transaction), ICharacterRepository
{
	private const string FindForUpdateSql = "SELECT item_id FROM characters WHERE item_id = @Id FOR UPDATE;";

	private const string SavePositionsSql = """
		UPDATE characters AS character
		SET position_x = position.x, position_y = position.y, position_z = position.z,
			position_heading = position.heading, position_observed_at = position.observed_at, updated_at = GREATEST(character.updated_at, @Now)
		FROM unnest(@Ids::uuid[], @Xs::double precision[], @Ys::double precision[],
			@Zs::double precision[], @Headings::double precision[], @ObservedAt::bigint[]) AS position(id, x, y, z, heading, observed_at)
		WHERE character.item_id = position.id AND character.status = 2
			AND character.position_observed_at < position.observed_at
		RETURNING character.item_id;
		""";

	private const string SelectFields = """
		item_id AS Id,
		health_percent AS HealthPercent, state_observed_at AS StateObservedAt,
		injury_version AS InjuryVersion,
		injury_sequence AS InjurySequence,
		injury_phase AS InjuryPhase,
		injury_last_damage_id AS InjuryLastDamageId,
		injury_last_damage_at AS InjuryLastDamageAt,
		injury_episode_id AS InjuryEpisodeId,
		injury_started_at AS InjuryStartedAt,
		injury_deadline AS InjuryDeadline,
		injury_history_from AS InjuryHistoryFrom,
		injury_consciousness AS InjuryConsciousness,
		injury_initial_damage_id AS InjuryInitialDamageId,
		injury_terminal_damage_id AS InjuryTerminalDamageId,
		injury_completed_at AS InjuryCompletedAt,
		injury_care_retry_at AS InjuryCareRetryAt,
		injury_recovery_mode AS InjuryRecoveryMode,
		injury_recovery_health_percent AS InjuryRecoveryHealthPercent,
		injury_recovery_x AS InjuryRecoveryX,
		injury_recovery_y AS InjuryRecoveryY,
		injury_recovery_z AS InjuryRecoveryZ,
		injury_recovery_heading AS InjuryRecoveryHeading,
		first_name AS FirstName,
		last_name AS LastName,
		date_of_birth AS DateOfBirth,
		gender AS Gender,
		status AS Status,
		equipped_item_return_slot AS EquippedItemReturnSlot,
		position_observed_at AS PositionObservedAt,
		position_x AS PositionX,
		position_y AS PositionY,
		position_z AS PositionZ,
		position_heading AS PositionHeading,
		appearance_head_shape_first_id AS AppearanceHeadShapeFirstId,
		appearance_head_shape_second_id AS AppearanceHeadShapeSecondId,
		appearance_head_shape_third_id AS AppearanceHeadShapeThirdId,
		appearance_head_skin_first_id AS AppearanceHeadSkinFirstId,
		appearance_head_skin_second_id AS AppearanceHeadSkinSecondId,
		appearance_head_skin_third_id AS AppearanceHeadSkinThirdId,
		appearance_head_shape_mix AS AppearanceHeadShapeMix,
		appearance_head_skin_mix AS AppearanceHeadSkinMix,
		appearance_head_third_mix AS AppearanceHeadThirdMix,
		appearance_nose_width AS AppearanceNoseWidth,
		appearance_nose_peak_height AS AppearanceNosePeakHeight,
		appearance_nose_peak_length AS AppearanceNosePeakLength,
		appearance_nose_bone_height AS AppearanceNoseBoneHeight,
		appearance_nose_peak_lowering AS AppearanceNosePeakLowering,
		appearance_nose_bone_twist AS AppearanceNoseBoneTwist,
		appearance_eyebrow_height AS AppearanceEyebrowHeight,
		appearance_eyebrow_depth AS AppearanceEyebrowDepth,
		appearance_cheekbone_height AS AppearanceCheekboneHeight,
		appearance_cheekbone_width AS AppearanceCheekboneWidth,
		appearance_cheeks_width AS AppearanceCheeksWidth,
		appearance_eyes AS AppearanceEyes,
		appearance_lips AS AppearanceLips,
		appearance_jaw_width AS AppearanceJawWidth,
		appearance_jaw_height AS AppearanceJawHeight,
		appearance_chin_length AS AppearanceChinLength,
		appearance_chin_position AS AppearanceChinPosition,
		appearance_chin_width AS AppearanceChinWidth,
		appearance_chin_shape AS AppearanceChinShape,
		appearance_neck_thickness AS AppearanceNeckThickness,
		appearance_eye_color_code AS AppearanceEyeColorCode,
		appearance_hair_code AS AppearanceHairCode,
		appearance_hair_primary_color_code AS AppearanceHairPrimaryColorCode,
		appearance_hair_highlight_color_code AS AppearanceHairHighlightColorCode,
		appearance_beard_code AS AppearanceBeardCode,
		appearance_beard_color_code AS AppearanceBeardColorCode,
		appearance_beard_secondary_color_code AS AppearanceBeardSecondaryColorCode,
		appearance_beard_opacity AS AppearanceBeardOpacity,
		appearance_eyebrows_code AS AppearanceEyebrowsCode,
		appearance_eyebrows_color_code AS AppearanceEyebrowsColorCode,
		appearance_eyebrows_secondary_color_code AS AppearanceEyebrowsSecondaryColorCode,
		appearance_eyebrows_opacity AS AppearanceEyebrowsOpacity,
		appearance_makeup_code AS AppearanceMakeupCode,
		appearance_makeup_color_code AS AppearanceMakeupColorCode,
		appearance_makeup_secondary_color_code AS AppearanceMakeupSecondaryColorCode,
		appearance_makeup_opacity AS AppearanceMakeupOpacity,
		appearance_blush_code AS AppearanceBlushCode,
		appearance_blush_color_code AS AppearanceBlushColorCode,
		appearance_blush_secondary_color_code AS AppearanceBlushSecondaryColorCode,
		appearance_blush_opacity AS AppearanceBlushOpacity,
		appearance_lipstick_code AS AppearanceLipstickCode,
		appearance_lipstick_color_code AS AppearanceLipstickColorCode,
		appearance_lipstick_secondary_color_code AS AppearanceLipstickSecondaryColorCode,
		appearance_lipstick_opacity AS AppearanceLipstickOpacity,
		appearance_skin_ageing_code AS AppearanceSkinAgeingCode,
		appearance_skin_ageing_opacity AS AppearanceSkinAgeingOpacity,
		appearance_skin_blemish_code AS AppearanceSkinBlemishCode,
		appearance_skin_blemish_opacity AS AppearanceSkinBlemishOpacity,
		appearance_skin_body_blemish_code AS AppearanceSkinBodyBlemishCode,
		appearance_skin_body_blemish_opacity AS AppearanceSkinBodyBlemishOpacity,
		appearance_skin_add_body_blemishes_code AS AppearanceSkinAddBodyBlemishesCode,
		appearance_skin_add_body_blemishes_opacity AS AppearanceSkinAddBodyBlemishesOpacity,
		appearance_skin_complexion_code AS AppearanceSkinComplexionCode,
		appearance_skin_complexion_opacity AS AppearanceSkinComplexionOpacity,
		appearance_skin_sun_damage_code AS AppearanceSkinSunDamageCode,
		appearance_skin_sun_damage_opacity AS AppearanceSkinSunDamageOpacity,
		appearance_skin_mole_code AS AppearanceSkinMoleCode,
		appearance_skin_mole_opacity AS AppearanceSkinMoleOpacity,
		appearance_chest_hair_code AS AppearanceChestHairCode,
		appearance_chest_hair_color_code AS AppearanceChestHairColorCode,
		appearance_chest_hair_secondary_color_code AS AppearanceChestHairSecondaryColorCode,
		appearance_chest_hair_opacity AS AppearanceChestHairOpacity,
		appearance_tattoo_codes AS AppearanceTattooCodes,
		created_at AS CreatedAt,
		updated_at AS UpdatedAt,
		settings::text AS SettingsJson
		""";

	private const string FindSql = $"""
		SELECT {SelectFields}
		FROM characters
		WHERE item_id = @Id;
		""";

	private const string InsertSql = """
		INSERT INTO characters (
			item_id,
			first_name,
			last_name,
			date_of_birth,
			gender,
			status,
			equipped_item_return_slot,
			settings,
			position_x,
			position_y,
			position_z,
			position_heading,
			appearance_head_shape_first_id,
			appearance_head_shape_second_id,
			appearance_head_shape_third_id,
			appearance_head_skin_first_id,
			appearance_head_skin_second_id,
			appearance_head_skin_third_id,
			appearance_head_shape_mix,
			appearance_head_skin_mix,
			appearance_head_third_mix,
			appearance_nose_width,
			appearance_nose_peak_height,
			appearance_nose_peak_length,
			appearance_nose_bone_height,
			appearance_nose_peak_lowering,
			appearance_nose_bone_twist,
			appearance_eyebrow_height,
			appearance_eyebrow_depth,
			appearance_cheekbone_height,
			appearance_cheekbone_width,
			appearance_cheeks_width,
			appearance_eyes,
			appearance_lips,
			appearance_jaw_width,
			appearance_jaw_height,
			appearance_chin_length,
			appearance_chin_position,
			appearance_chin_width,
			appearance_chin_shape,
			appearance_neck_thickness,
			appearance_eye_color_code,
			appearance_hair_code,
			appearance_hair_primary_color_code,
			appearance_hair_highlight_color_code,
			appearance_beard_code,
			appearance_beard_color_code,
			appearance_beard_secondary_color_code,
			appearance_beard_opacity,
			appearance_eyebrows_code,
			appearance_eyebrows_color_code,
			appearance_eyebrows_secondary_color_code,
			appearance_eyebrows_opacity,
			appearance_makeup_code,
			appearance_makeup_color_code,
			appearance_makeup_secondary_color_code,
			appearance_makeup_opacity,
			appearance_blush_code,
			appearance_blush_color_code,
			appearance_blush_secondary_color_code,
			appearance_blush_opacity,
			appearance_lipstick_code,
			appearance_lipstick_color_code,
			appearance_lipstick_secondary_color_code,
			appearance_lipstick_opacity,
			appearance_skin_ageing_code,
			appearance_skin_ageing_opacity,
			appearance_skin_blemish_code,
			appearance_skin_blemish_opacity,
			appearance_skin_body_blemish_code,
			appearance_skin_body_blemish_opacity,
			appearance_skin_add_body_blemishes_code,
			appearance_skin_add_body_blemishes_opacity,
			appearance_skin_complexion_code,
			appearance_skin_complexion_opacity,
			appearance_skin_sun_damage_code,
			appearance_skin_sun_damage_opacity,
			appearance_skin_mole_code,
			appearance_skin_mole_opacity,
			appearance_chest_hair_code,
			appearance_chest_hair_color_code,
			appearance_chest_hair_secondary_color_code,
			appearance_chest_hair_opacity,
			appearance_tattoo_codes,
			created_at,
			updated_at
		)
		VALUES (
			@Id,
			@FirstName,
			@LastName,
			@DateOfBirth,
			@Gender,
			@Status,
			@EquippedItemReturnSlot,
			CAST(@SettingsJson AS jsonb),
			@PositionX,
			@PositionY,
			@PositionZ,
			@PositionHeading,
			@AppearanceHeadShapeFirstId,
			@AppearanceHeadShapeSecondId,
			@AppearanceHeadShapeThirdId,
			@AppearanceHeadSkinFirstId,
			@AppearanceHeadSkinSecondId,
			@AppearanceHeadSkinThirdId,
			@AppearanceHeadShapeMix,
			@AppearanceHeadSkinMix,
			@AppearanceHeadThirdMix,
			@AppearanceNoseWidth,
			@AppearanceNosePeakHeight,
			@AppearanceNosePeakLength,
			@AppearanceNoseBoneHeight,
			@AppearanceNosePeakLowering,
			@AppearanceNoseBoneTwist,
			@AppearanceEyebrowHeight,
			@AppearanceEyebrowDepth,
			@AppearanceCheekboneHeight,
			@AppearanceCheekboneWidth,
			@AppearanceCheeksWidth,
			@AppearanceEyes,
			@AppearanceLips,
			@AppearanceJawWidth,
			@AppearanceJawHeight,
			@AppearanceChinLength,
			@AppearanceChinPosition,
			@AppearanceChinWidth,
			@AppearanceChinShape,
			@AppearanceNeckThickness,
			@AppearanceEyeColorCode,
			@AppearanceHairCode,
			@AppearanceHairPrimaryColorCode,
			@AppearanceHairHighlightColorCode,
			@AppearanceBeardCode,
			@AppearanceBeardColorCode,
			@AppearanceBeardSecondaryColorCode,
			@AppearanceBeardOpacity,
			@AppearanceEyebrowsCode,
			@AppearanceEyebrowsColorCode,
			@AppearanceEyebrowsSecondaryColorCode,
			@AppearanceEyebrowsOpacity,
			@AppearanceMakeupCode,
			@AppearanceMakeupColorCode,
			@AppearanceMakeupSecondaryColorCode,
			@AppearanceMakeupOpacity,
			@AppearanceBlushCode,
			@AppearanceBlushColorCode,
			@AppearanceBlushSecondaryColorCode,
			@AppearanceBlushOpacity,
			@AppearanceLipstickCode,
			@AppearanceLipstickColorCode,
			@AppearanceLipstickSecondaryColorCode,
			@AppearanceLipstickOpacity,
			@AppearanceSkinAgeingCode,
			@AppearanceSkinAgeingOpacity,
			@AppearanceSkinBlemishCode,
			@AppearanceSkinBlemishOpacity,
			@AppearanceSkinBodyBlemishCode,
			@AppearanceSkinBodyBlemishOpacity,
			@AppearanceSkinAddBodyBlemishesCode,
			@AppearanceSkinAddBodyBlemishesOpacity,
			@AppearanceSkinComplexionCode,
			@AppearanceSkinComplexionOpacity,
			@AppearanceSkinSunDamageCode,
			@AppearanceSkinSunDamageOpacity,
			@AppearanceSkinMoleCode,
			@AppearanceSkinMoleOpacity,
			@AppearanceChestHairCode,
			@AppearanceChestHairColorCode,
			@AppearanceChestHairSecondaryColorCode,
			@AppearanceChestHairOpacity,
			@AppearanceTattooCodes,
			@CreatedAt,
			@UpdatedAt
		);
		""";

	private const string UpdateSql = """
		UPDATE characters
		SET
			first_name = @FirstName,
			last_name = @LastName,
			date_of_birth = @DateOfBirth,
			gender = @Gender,
			status = @Status,
			equipped_item_return_slot = @EquippedItemReturnSlot,
			position_x = CASE WHEN @HasPositionChanges THEN @PositionX ELSE position_x END,
			position_y = CASE WHEN @HasPositionChanges THEN @PositionY ELSE position_y END,
			position_z = CASE WHEN @HasPositionChanges THEN @PositionZ ELSE position_z END,
			position_heading = CASE WHEN @HasPositionChanges THEN @PositionHeading ELSE position_heading END,
			position_observed_at = CASE WHEN @HasPositionChanges THEN GREATEST(position_observed_at, (extract(epoch FROM @UpdatedAt::timestamptz) * 1000)::bigint) ELSE position_observed_at END,
			appearance_head_shape_first_id = @AppearanceHeadShapeFirstId,
			appearance_head_shape_second_id = @AppearanceHeadShapeSecondId,
			appearance_head_shape_third_id = @AppearanceHeadShapeThirdId,
			appearance_head_skin_first_id = @AppearanceHeadSkinFirstId,
			appearance_head_skin_second_id = @AppearanceHeadSkinSecondId,
			appearance_head_skin_third_id = @AppearanceHeadSkinThirdId,
			appearance_head_shape_mix = @AppearanceHeadShapeMix,
			appearance_head_skin_mix = @AppearanceHeadSkinMix,
			appearance_head_third_mix = @AppearanceHeadThirdMix,
			appearance_nose_width = @AppearanceNoseWidth,
			appearance_nose_peak_height = @AppearanceNosePeakHeight,
			appearance_nose_peak_length = @AppearanceNosePeakLength,
			appearance_nose_bone_height = @AppearanceNoseBoneHeight,
			appearance_nose_peak_lowering = @AppearanceNosePeakLowering,
			appearance_nose_bone_twist = @AppearanceNoseBoneTwist,
			appearance_eyebrow_height = @AppearanceEyebrowHeight,
			appearance_eyebrow_depth = @AppearanceEyebrowDepth,
			appearance_cheekbone_height = @AppearanceCheekboneHeight,
			appearance_cheekbone_width = @AppearanceCheekboneWidth,
			appearance_cheeks_width = @AppearanceCheeksWidth,
			appearance_eyes = @AppearanceEyes,
			appearance_lips = @AppearanceLips,
			appearance_jaw_width = @AppearanceJawWidth,
			appearance_jaw_height = @AppearanceJawHeight,
			appearance_chin_length = @AppearanceChinLength,
			appearance_chin_position = @AppearanceChinPosition,
			appearance_chin_width = @AppearanceChinWidth,
			appearance_chin_shape = @AppearanceChinShape,
			appearance_neck_thickness = @AppearanceNeckThickness,
			appearance_eye_color_code = @AppearanceEyeColorCode,
			appearance_hair_code = @AppearanceHairCode,
			appearance_hair_primary_color_code = @AppearanceHairPrimaryColorCode,
			appearance_hair_highlight_color_code = @AppearanceHairHighlightColorCode,
			appearance_beard_code = @AppearanceBeardCode,
			appearance_beard_color_code = @AppearanceBeardColorCode,
			appearance_beard_secondary_color_code = @AppearanceBeardSecondaryColorCode,
			appearance_beard_opacity = @AppearanceBeardOpacity,
			appearance_eyebrows_code = @AppearanceEyebrowsCode,
			appearance_eyebrows_color_code = @AppearanceEyebrowsColorCode,
			appearance_eyebrows_secondary_color_code = @AppearanceEyebrowsSecondaryColorCode,
			appearance_eyebrows_opacity = @AppearanceEyebrowsOpacity,
			appearance_makeup_code = @AppearanceMakeupCode,
			appearance_makeup_color_code = @AppearanceMakeupColorCode,
			appearance_makeup_secondary_color_code = @AppearanceMakeupSecondaryColorCode,
			appearance_makeup_opacity = @AppearanceMakeupOpacity,
			appearance_blush_code = @AppearanceBlushCode,
			appearance_blush_color_code = @AppearanceBlushColorCode,
			appearance_blush_secondary_color_code = @AppearanceBlushSecondaryColorCode,
			appearance_blush_opacity = @AppearanceBlushOpacity,
			appearance_lipstick_code = @AppearanceLipstickCode,
			appearance_lipstick_color_code = @AppearanceLipstickColorCode,
			appearance_lipstick_secondary_color_code = @AppearanceLipstickSecondaryColorCode,
			appearance_lipstick_opacity = @AppearanceLipstickOpacity,
			appearance_skin_ageing_code = @AppearanceSkinAgeingCode,
			appearance_skin_ageing_opacity = @AppearanceSkinAgeingOpacity,
			appearance_skin_blemish_code = @AppearanceSkinBlemishCode,
			appearance_skin_blemish_opacity = @AppearanceSkinBlemishOpacity,
			appearance_skin_body_blemish_code = @AppearanceSkinBodyBlemishCode,
			appearance_skin_body_blemish_opacity = @AppearanceSkinBodyBlemishOpacity,
			appearance_skin_add_body_blemishes_code = @AppearanceSkinAddBodyBlemishesCode,
			appearance_skin_add_body_blemishes_opacity = @AppearanceSkinAddBodyBlemishesOpacity,
			appearance_skin_complexion_code = @AppearanceSkinComplexionCode,
			appearance_skin_complexion_opacity = @AppearanceSkinComplexionOpacity,
			appearance_skin_sun_damage_code = @AppearanceSkinSunDamageCode,
			appearance_skin_sun_damage_opacity = @AppearanceSkinSunDamageOpacity,
			appearance_skin_mole_code = @AppearanceSkinMoleCode,
			appearance_skin_mole_opacity = @AppearanceSkinMoleOpacity,
			appearance_chest_hair_code = @AppearanceChestHairCode,
			appearance_chest_hair_color_code = @AppearanceChestHairColorCode,
			appearance_chest_hair_secondary_color_code = @AppearanceChestHairSecondaryColorCode,
			appearance_chest_hair_opacity = @AppearanceChestHairOpacity,
			appearance_tattoo_codes = @AppearanceTattooCodes,
			updated_at = GREATEST(updated_at, @UpdatedAt)
		WHERE item_id = @Id;
		""";

	private const string UpdateSettingSql = """
		UPDATE characters
		SET
			settings = jsonb_set(
				COALESCE(settings, '{}'::jsonb),
				ARRAY[@SettingName]::text[],
				CAST(@ValueJson AS jsonb),
				true),
			updated_at = GREATEST(updated_at, @UpdatedAt)
		WHERE item_id = @CharacterId
		RETURNING settings::text;
		""";

	public Task<IReadOnlyList<Guid>> SavePositionsAsync(IReadOnlyList<CharacterPositionUpdate> positions, DateTimeOffset now, CancellationToken cancellationToken = default)
	{
		return QueryManyAsync<Guid>(SavePositionsSql, new
		{
			Ids = positions.Select(item => item.CharacterId).ToArray(),
			Xs = positions.Select(item => item.Position.X).ToArray(),
			Ys = positions.Select(item => item.Position.Y).ToArray(),
			Zs = positions.Select(item => item.Position.Z).ToArray(),
			Headings = positions.Select(item => item.Position.Heading).ToArray(),
			ObservedAt = positions.Select(item => item.ObservedAtUnixMilliseconds).ToArray(),
			Now = now,
		}, cancellationToken);
	}

	public async Task<Character?> FindByIdAsync(
		Guid id,
		CancellationToken cancellationToken = default)
	{
		if (id == Guid.Empty)
		{
			throw new ArgumentException("Ідентифікатор персонажа не може бути порожнім.", nameof(id));
		}

		CharacterModel? model = await QuerySingleOrDefaultAsync<CharacterModel>(
			FindSql,
			new { Id = id },
			cancellationToken);
		if (model is null)
		{
			return null;
		}

		RestoreSettings(model);
		return await RestoreInventoryAsync(model.ToDomain(), cancellationToken);
	}

	public async Task<Character?> FindByIdForUpdateAsync(Guid id, CancellationToken cancellationToken = default)
	{
		if (UnitOfWork.Transaction is null)
		{
			throw new InvalidOperationException("Character write locks require an active transaction.");
		}
		Guid? lockedId = await QuerySingleOrDefaultAsync<Guid?>(
			FindForUpdateSql, new { Id = id }, cancellationToken);
		return lockedId is null ? null : await FindByIdAsync(id, cancellationToken);
	}

	public Task<string?> FindCreationCommandAsync(Guid characterId, Guid operationId, CancellationToken cancellationToken = default)
	{
		return QuerySingleOrDefaultAsync<string>("SELECT fingerprint FROM character_creation_commands WHERE character_id=@CharacterId AND operation_id=@OperationId;",
				new { CharacterId = characterId, OperationId = operationId }, cancellationToken);
	}

	public Task RecordCreationCommandAsync(Guid characterId, Guid operationId, string fingerprint, CancellationToken cancellationToken = default)
	{
		return ExecuteCommandAsync("INSERT INTO character_creation_commands (character_id, operation_id, fingerprint) VALUES (@CharacterId, @OperationId, @Fingerprint);",
				new { CharacterId = characterId, OperationId = operationId, Fingerprint = fingerprint }, cancellationToken);
	}

	public Task CreateAsync(
		Character character,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			CharacterModel model = CharacterModel.FromDomain(character);
			model.SettingsJson = JsonSerializer.Serialize(model.Settings, serializerOptions);
			_ = await ExecuteAsync(
				InsertSql,
				model,
				transactionCancellationToken);
		}, cancellationToken);
	}

	private async Task<Character> RestoreInventoryAsync(Character character, CancellationToken cancellationToken)
	{
		await LoadInventoryTreeAsync(
			character,
			async (itemId, quantity, token) =>
			{
				Lens? lens = await lensRepository.FindByIdAsync(itemId, quantity, token);
				if (lens is not null)
				{
					return lens;
				}

				ClothingBackpack? backpack = await backpackRepository.FindByIdAsync(itemId, quantity, token);
				if (backpack is not null)
				{
					return backpack;
				}

				ClothingOutfit? outfit = await outfitRepository.FindByIdAsync(itemId, token);
				if (outfit is not null)
				{
					return outfit;
				}

				return await clothingRepository.FindByIdAsync(itemId, quantity, token)
					?? throw new InvalidOperationException($"Предмет інвентаря {itemId} не знайдений.");
			},
			cancellationToken);
		_ = character.GetOutfit();
		return character;
	}

	public Task SaveAsync(
		Character character,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return ExecuteInTransactionAsync(async (connection, databaseTransaction, transactionCancellationToken) =>
		{
			CharacterModel model = CharacterModel.FromDomain(character);
			// Do not bind CharacterModel.Settings: it is a JSON dictionary and is persisted
			// through UpdateSettingAsync, not through this character update statement.
			var parameters = new
			{
				model.Id,
				model.FirstName,
				model.LastName,
				model.DateOfBirth,
				model.Gender,
				model.Status,
				model.EquippedItemReturnSlot,
				character.HasPositionChanges,
				model.PositionX,
				model.PositionY,
				model.PositionZ,
				model.PositionHeading,
				model.UpdatedAt,
				model.AppearanceHeadShapeFirstId,
				model.AppearanceHeadShapeSecondId,
				model.AppearanceHeadShapeThirdId,
				model.AppearanceHeadSkinFirstId,
				model.AppearanceHeadSkinSecondId,
				model.AppearanceHeadSkinThirdId,
				model.AppearanceHeadShapeMix,
				model.AppearanceHeadSkinMix,
				model.AppearanceHeadThirdMix,
				model.AppearanceNoseWidth,
				model.AppearanceNosePeakHeight,
				model.AppearanceNosePeakLength,
				model.AppearanceNoseBoneHeight,
				model.AppearanceNosePeakLowering,
				model.AppearanceNoseBoneTwist,
				model.AppearanceEyebrowHeight,
				model.AppearanceEyebrowDepth,
				model.AppearanceCheekboneHeight,
				model.AppearanceCheekboneWidth,
				model.AppearanceCheeksWidth,
				model.AppearanceEyes,
				model.AppearanceLips,
				model.AppearanceJawWidth,
				model.AppearanceJawHeight,
				model.AppearanceChinLength,
				model.AppearanceChinPosition,
				model.AppearanceChinWidth,
				model.AppearanceChinShape,
				model.AppearanceNeckThickness,
				model.AppearanceEyeColorCode,
				model.AppearanceHairCode,
				model.AppearanceHairPrimaryColorCode,
				model.AppearanceHairHighlightColorCode,
				model.AppearanceBeardCode,
				model.AppearanceBeardColorCode,
				model.AppearanceBeardSecondaryColorCode,
				model.AppearanceBeardOpacity,
				model.AppearanceEyebrowsCode,
				model.AppearanceEyebrowsColorCode,
				model.AppearanceEyebrowsSecondaryColorCode,
				model.AppearanceEyebrowsOpacity,
				model.AppearanceMakeupCode,
				model.AppearanceMakeupColorCode,
				model.AppearanceMakeupSecondaryColorCode,
				model.AppearanceMakeupOpacity,
				model.AppearanceBlushCode,
				model.AppearanceBlushColorCode,
				model.AppearanceBlushSecondaryColorCode,
				model.AppearanceBlushOpacity,
				model.AppearanceLipstickCode,
				model.AppearanceLipstickColorCode,
				model.AppearanceLipstickSecondaryColorCode,
				model.AppearanceLipstickOpacity,
				model.AppearanceSkinAgeingCode,
				model.AppearanceSkinAgeingOpacity,
				model.AppearanceSkinBlemishCode,
				model.AppearanceSkinBlemishOpacity,
				model.AppearanceSkinBodyBlemishCode,
				model.AppearanceSkinBodyBlemishOpacity,
				model.AppearanceSkinAddBodyBlemishesCode,
				model.AppearanceSkinAddBodyBlemishesOpacity,
				model.AppearanceSkinComplexionCode,
				model.AppearanceSkinComplexionOpacity,
				model.AppearanceSkinSunDamageCode,
				model.AppearanceSkinSunDamageOpacity,
				model.AppearanceSkinMoleCode,
				model.AppearanceSkinMoleOpacity,
				model.AppearanceChestHairCode,
				model.AppearanceChestHairColorCode,
				model.AppearanceChestHairSecondaryColorCode,
				model.AppearanceChestHairOpacity,
				model.AppearanceTattooCodes,
			};
			var affectedRows = await ExecuteAsync(
				UpdateSql,
				parameters,
				transactionCancellationToken);
			if (affectedRows > 0)
			{
				UnitOfWork.RegisterPostCommit(() =>
				{
					character.AcceptPositionChanges(new(model.PositionX, model.PositionY, model.PositionZ, model.PositionHeading));
					return Task.CompletedTask;
				});
			}
		}, cancellationToken);
	}

	public async Task<Dictionary<string, JsonElement>?> UpdateSettingAsync(
		Guid characterId,
		SettingName settingName,
		string valueJson,
		DateTimeOffset now,
		CancellationToken cancellationToken = default)
	{
		if (characterId == Guid.Empty)
		{
			throw new ArgumentException("Ідентифікатор персонажа не може бути порожнім.", nameof(characterId));
		}

		ArgumentNullException.ThrowIfNull(settingName);
		ArgumentNullException.ThrowIfNull(valueJson);

		var settingsJson = await QuerySingleOrDefaultAsync<string>(
			UpdateSettingSql,
			new
			{
				CharacterId = characterId,
				SettingName = settingName.Value,
				ValueJson = valueJson,
				UpdatedAt = now
			},
			cancellationToken);

		return settingsJson is null
			? null
			: JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(settingsJson, serializerOptions)
				?? new Dictionary<string, JsonElement>(StringComparer.Ordinal);
	}

	private void RestoreSettings(CharacterModel model)
	{
		model.Settings = string.IsNullOrWhiteSpace(model.SettingsJson)
			? new Dictionary<string, JsonElement>(StringComparer.Ordinal)
			: JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(model.SettingsJson, serializerOptions)
				?? new Dictionary<string, JsonElement>(StringComparer.Ordinal);
		model.SettingsJson = null;
	}

	public Task SaveInventoryAsync(
		Character character,
		IReadOnlyCollection<Inventory> changedInventories,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		ArgumentNullException.ThrowIfNull(changedInventories);
		ArgumentNullException.ThrowIfNull(changes);
		Guid rootInventoryId = character.RootInventory.Id;
		foreach (Inventory inventory in changedInventories)
		{
			ArgumentNullException.ThrowIfNull(inventory);
			if (inventory.RootInventory.Id != rootInventoryId)
			{
				throw new InventoryOperationItemChangeInvalidException();
			}
		}

		return ExecuteInTransactionAsync(
			async (_, _, transactionCancellationToken) =>
			{
				await SaveInventoriesAndOperationAsync(
					changedInventories,
					context,
					changes,
					transactionCancellationToken);
				_ = await ExecuteAsync(
					"UPDATE characters SET equipped_item_return_slot = @EquippedItemReturnSlot WHERE item_id = @CharacterId;",
					new
					{
						CharacterId = character.Id,
						character.EquippedItemReturnSlot
					},
					transactionCancellationToken);
			},
			cancellationToken);
	}
	public async Task SaveVitalsAsync(IReadOnlyList<CharacterVitalsUpdate> updates, CancellationToken cancellationToken)
	{
		var rows = JsonSerializer.Serialize(updates.Select(update => new
		{
			id = update.CharacterId,
			observed_at = update.ObservedAt,
			health = update.State.HealthPercent,
			version = update.State.InjuryState.Version,
			sequence = update.State.InjuryState.Sequence,
			phase = (short)update.State.InjuryState.Phase,
			last_damage_id = update.State.InjuryState.LastDamageId,
			last_damage_at = update.State.InjuryState.LastDamageAt,
			episode_id = update.State.InjuryState.EpisodeId,
			started_at = update.State.InjuryState.StartedAt,
			deadline = update.State.InjuryState.Deadline,
			history_from = update.State.InjuryState.HistoryFrom,
			consciousness = update.State.InjuryState.Consciousness,
			initial_damage_id = update.State.InjuryState.InitialDamageId,
			terminal_damage_id = update.State.InjuryState.TerminalDamageId,
			completed_at = update.State.InjuryState.CompletedAt,
			care_retry_at = update.State.InjuryState.CareRetryAt,
			recovery_mode = (short)update.State.InjuryState.RecoveryMode,
			recovery_health_percent = update.State.InjuryState.RecoveryHealthPercent,
			recovery_x = update.State.InjuryState.RecoveryX,
			recovery_y = update.State.InjuryState.RecoveryY,
			recovery_z = update.State.InjuryState.RecoveryZ,
			recovery_heading = update.State.InjuryState.RecoveryHeading
		}));
		// Deleted/non-playing characters are obsolete observations, acknowledged as no-ops.
		_ = await ExecuteAsync("""
			WITH incoming AS (
				SELECT * FROM jsonb_to_recordset(@Rows::jsonb) AS r(
					id uuid, observed_at bigint, health double precision,
					version bigint,
					sequence bigint,
					phase smallint,
					last_damage_id uuid,
					last_damage_at bigint,
					episode_id varchar(96),
					started_at bigint,
					deadline bigint,
					history_from bigint,
					consciousness real,
					initial_damage_id uuid,
					terminal_damage_id uuid,
					completed_at bigint,
					care_retry_at bigint,
					recovery_mode smallint,
					recovery_health_percent double precision,
					recovery_x double precision,
					recovery_y double precision,
					recovery_z double precision,
					recovery_heading double precision
				)
			)
			UPDATE characters c SET
				health_percent = r.health,
				injury_version = r.version,
				injury_sequence = r.sequence,
				injury_phase = r.phase,
				injury_last_damage_id = r.last_damage_id,
				injury_last_damage_at = r.last_damage_at,
				injury_episode_id = r.episode_id,
				injury_started_at = r.started_at,
				injury_deadline = r.deadline,
				injury_history_from = r.history_from,
				injury_consciousness = r.consciousness,
				injury_initial_damage_id = r.initial_damage_id,
				injury_terminal_damage_id = r.terminal_damage_id,
				injury_completed_at = r.completed_at,
				injury_care_retry_at = r.care_retry_at,
				injury_recovery_mode = r.recovery_mode,
				injury_recovery_health_percent = r.recovery_health_percent,
				injury_recovery_x = r.recovery_x,
				injury_recovery_y = r.recovery_y,
				injury_recovery_z = r.recovery_z,
				injury_recovery_heading = r.recovery_heading,
				state_observed_at = r.observed_at,
				updated_at = GREATEST(c.updated_at, CURRENT_TIMESTAMP)
			FROM incoming r
			WHERE c.item_id = r.id AND c.status = 2 AND c.state_observed_at < r.observed_at;
			""", new { Rows = rows }, cancellationToken);
	}
	public async Task SaveSessionsAsync(IReadOnlyList<CharacterSessionUpdate> updates, CancellationToken cancellationToken)
	{
		var rows = JsonSerializer.Serialize(updates.Select(update => new
		{
			character_id = update.CharacterId,
			session_id = update.SessionId,
			player_id = update.PlayerId,
			started_at = update.StartedAt,
			last_seen_at = update.LastSeenAt,
			ended_at = update.EndedAt
		}));
		IReadOnlyList<string> conflicts = await QueryManyAsync<string>("""
   WITH incoming AS (SELECT r.* FROM jsonb_to_recordset(@Rows::jsonb) AS r(session_id text,character_id uuid,player_id integer,started_at bigint,last_seen_at bigint,ended_at bigint)
    JOIN characters c ON c.item_id=r.character_id AND c.status=2),
   written AS (INSERT INTO character_sessions AS current (session_id,character_id,player_id,started_at,last_seen_at,ended_at)
    SELECT session_id,character_id,player_id,started_at,last_seen_at,ended_at FROM incoming ORDER BY session_id
    ON CONFLICT (session_id) DO UPDATE SET last_seen_at=GREATEST(current.last_seen_at,EXCLUDED.last_seen_at),
     ended_at=COALESCE(current.ended_at,EXCLUDED.ended_at)
    WHERE current.character_id=EXCLUDED.character_id
     AND current.player_id=EXCLUDED.player_id AND current.started_at=EXCLUDED.started_at
    RETURNING session_id)
   SELECT incoming.session_id FROM incoming LEFT JOIN written USING(session_id) WHERE written.session_id IS NULL;
   """, new { Rows = rows }, cancellationToken);
		if (conflicts.Count != 0)
		{
			throw new CharacterSessionConflictException();
		}
	}
}
