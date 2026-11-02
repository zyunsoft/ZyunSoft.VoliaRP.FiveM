import Alpine from 'alpinejs';

import template from './character-selection.njk?template';
import type { UiModule, UiModuleContext } from '../../core/ui-module';
import { getTwoFactor } from '../../features/two-factor/two-factor';

export interface CharacterSelectionCharacter {
	itemInstanceId: string | number;
	status: number;
	firstName: string;
	lastName: string;
	inUse?: boolean;
}

interface CharacterSelectionPayload {
	characters: CharacterSelectionCharacter[];
	selectedCharacterId: string | number | null;
	previewRequestId?: number;
	previewPending?: boolean;
	previewError?: boolean;
}

interface CharacterSelectionController {
	characters: CharacterSelectionCharacter[];
	selectedCharacterId: string | number | null;
	pendingCharacterId: string | number | null;
	pendingPreviewRequestId: number | null;
	previewError: boolean;
	genderSelectionOpen: boolean;

	fullName(character: CharacterSelectionCharacter): string;
	canPlay(character: CharacterSelectionCharacter): boolean;
	canEdit(character: CharacterSelectionCharacter): boolean;
	actionLabel(character: CharacterSelectionCharacter | null): string;
	isSelected(character: CharacterSelectionCharacter): boolean;
	slotLabel(character: CharacterSelectionCharacter, index: number): string;
	selectSlot(character: CharacterSelectionCharacter): void;
	stepCharacter(direction: -1 | 1): void;
	execute(): void;
	play(): void;
	edit(): void;
	create(): void;
	confirmCreationGender(gender: 1 | 2): void;
	cancelCreation(): void;
}

const getCharacterId = (character: CharacterSelectionCharacter): string => String(character.itemInstanceId);

class CharacterSelectionControllerImpl implements CharacterSelectionController {
	private readonly requests = new AbortController();
	destroy(): void {
		this.requests.abort();
	}
	private postNui = (endpoint: string, payload: unknown = {}): Promise<void> | null => {
		if (!this.context.nui.isGame) return null;
		return this.context.nui.post(endpoint, payload, this.requests.signal).then((result) => {
			if (result.ok === false) throw new Error(result.error ?? `NUI request rejected: ${endpoint}`);
		});
	};
	characters: CharacterSelectionCharacter[] = [];
	selectedCharacterId: string | number | null = null;
	pendingCharacterId: string | number | null = null;
	pendingPreviewRequestId: number | null = null;
	previewError = false;
	genderSelectionOpen = false;
	private nextPreviewRequestId = 0;
	private previewErrorNotified = false;

	constructor(
		private readonly context: Pick<UiModuleContext, 'screens' | 'nui'>,
		private readonly notifyAction: (message: string, title: string) => void,
	) {}

	get selectedCharacter(): CharacterSelectionCharacter | null {
		if (this.selectedCharacterId === null) {
			return null;
		}

		return this.characters.find((character) => getCharacterId(character) === String(this.selectedCharacterId)) ?? null;
	}
	get navigationDisabled(): boolean {
		return this.characters.length < 2 || this.pendingCharacterId !== null || this.context.screens.actionPending || this.genderSelectionOpen;
	}
	stepCharacter(direction: -1 | 1): void {
		if (this.navigationDisabled) return;
		const current = this.characters.findIndex((character) => this.isSelected(character));
		const index = (current + direction + this.characters.length) % this.characters.length;
		this.selectSlot(this.characters[index]!);
	}

	fullName(character: CharacterSelectionCharacter): string {
		return `${character.firstName} ${character.lastName}`.trim();
	}

	canPlay(character: CharacterSelectionCharacter): boolean {
		return !character.inUse && character.status === 3 && this.pendingCharacterId === null && !this.context.screens.actionPending;
	}

	canEdit(character: CharacterSelectionCharacter): boolean {
		return (
			!character.inUse &&
			(character.status === 1 || character.status === 2) &&
			this.pendingCharacterId === null &&
			!this.context.screens.actionPending
		);
	}

	actionLabel(character: CharacterSelectionCharacter | null): string {
		if (character?.inUse) return 'У грі';
		if (character === null) {
			return 'Створити персонажа';
		}

		if (character.status === 1) {
			return 'Створити персонажа';
		}

		if (character.status === 2) {
			return 'Продовжити редагування';
		}

		return 'Почати грати';
	}

	isSelected(character: CharacterSelectionCharacter): boolean {
		return getCharacterId(character) === String(this.selectedCharacterId);
	}

	slotLabel(character: CharacterSelectionCharacter, index: number): string {
		return `Персонаж ${index + 1}: ${character.status === 1 ? 'Новий персонаж' : this.fullName(character)}${character.inUse ? ' — використовується іншою сесією' : ''}`;
	}

	selectSlot(character: CharacterSelectionCharacter): void {
		if (this.pendingCharacterId !== null || this.context.screens.actionPending || this.genderSelectionOpen) return;
		if (this.isSelected(character) && !this.previewError) {
			return;
		}

		this.nextPreviewRequestId += 1;
		this.pendingPreviewRequestId = this.nextPreviewRequestId;
		const requestId = this.pendingPreviewRequestId;
		this.pendingCharacterId = character.itemInstanceId;
		this.previewError = false;
		this.selectedCharacterId = character.itemInstanceId;
		const request = this.postNui('character-selection-preview', {
			characterId: getCharacterId(character),
			requestId: this.pendingPreviewRequestId,
		});
		void request?.catch(() => {
			if (this.requests.signal.aborted) return;
			if (this.pendingPreviewRequestId !== requestId) return;
			this.pendingCharacterId = null;
			this.pendingPreviewRequestId = null;
			this.previewError = true;
		});
	}

	execute(): void {
		if (this.pendingPreviewRequestId !== null || this.pendingCharacterId !== null) {
			return;
		}
		if (this.context.screens.actionPending) return;
		if (this.selectedCharacter?.inUse) return;
		if (this.previewError && this.selectedCharacter !== null) {
			this.selectSlot(this.selectedCharacter);
			return;
		}

		if (this.selectedCharacter === null) {
			this.create();
			return;
		}
		if (this.selectedCharacter.status === 1) {
			this.create();
			return;
		}

		if (this.selectedCharacter?.status === 3) {
			this.play();
			return;
		}

		this.edit();
	}

	play(): void {
		if (this.selectedCharacter === null || !this.canPlay(this.selectedCharacter)) {
			return;
		}

		const characterId = getCharacterId(this.selectedCharacter);
		void getTwoFactor()
			.authorize()
			.then((allowed) => {
				if (
					!allowed ||
					this.requests.signal.aborted ||
					this.context.screens.current?.id !== 'character-selection' ||
					this.selectedCharacter === null ||
					getCharacterId(this.selectedCharacter) !== characterId ||
					!this.canPlay(this.selectedCharacter)
				)
					return;
				this.requestAction('character-selection-play', { characterId });
			});
	}

	edit(): void {
		if (this.selectedCharacter === null || !this.canEdit(this.selectedCharacter)) {
			return;
		}

		const endpoint = this.selectedCharacter.status === 1 ? 'character-selection-continue' : 'character-selection-edit';
		this.requestAction(endpoint, { characterId: getCharacterId(this.selectedCharacter) });
	}

	create(): void {
		if (this.pendingCharacterId !== null || this.context.screens.actionPending) return;
		this.genderSelectionOpen = true;
	}

	confirmCreationGender(gender: 1 | 2): void {
		if (!this.genderSelectionOpen || this.context.screens.actionPending || (gender !== 1 && gender !== 2)) return;
		if (this.selectedCharacter === null || !this.canEdit(this.selectedCharacter) || this.selectedCharacter.status !== 1) return;
		this.genderSelectionOpen = false;
		this.requestAction('character-selection-create', { gender, characterId: getCharacterId(this.selectedCharacter) });
	}

	cancelCreation(): void {
		this.genderSelectionOpen = false;
	}

	applyState(payload: CharacterSelectionPayload): void {
		this.characters = payload.characters ?? [];
		if (!payload.previewError) this.previewErrorNotified = false;
		const previewRequestId = Number.isSafeInteger(payload.previewRequestId) ? payload.previewRequestId! : null;
		if (previewRequestId !== null) {
			this.nextPreviewRequestId = Math.max(this.nextPreviewRequestId, previewRequestId);
		}

		if (this.pendingPreviewRequestId !== null && (previewRequestId === null || previewRequestId < this.pendingPreviewRequestId)) {
			return;
		}

		const selectedCharacter =
			payload.selectedCharacterId === null
				? undefined
				: this.characters.find((character) => getCharacterId(character) === String(payload.selectedCharacterId));
		this.selectedCharacterId = selectedCharacter?.itemInstanceId ?? this.characters[0]?.itemInstanceId ?? null;
		if (payload.previewPending === true && previewRequestId !== null) {
			this.pendingCharacterId = selectedCharacter?.itemInstanceId ?? null;
			this.pendingPreviewRequestId = previewRequestId;
			this.previewError = false;
		} else {
			this.pendingCharacterId = null;
			this.pendingPreviewRequestId = null;
			this.previewError = payload.previewError === true;
		}

		if (payload.previewError === true && (previewRequestId === null || previewRequestId === 0) && !this.previewErrorNotified) {
			this.previewErrorNotified = true;
			this.notifyAction('Не вдалося вибрати персонажа. Спробуйте ще раз.', 'Вибір персонажа');
		}
	}

	private requestAction(endpoint: string, payload: unknown = {}): void {
		const finish = this.context.screens.beginAction();
		if (!finish) return;

		const request = this.postNui(endpoint, payload);
		if (request === null) {
			finish();
			return;
		}

		void request.catch(() => {}).finally(finish);
	}
}

export const characterSelectionModule: UiModule = {
	id: 'character-selection',
	register(context: UiModuleContext): void {
		let controller: CharacterSelectionControllerImpl | null = null;
		context.scope.own(() => {
			controller?.destroy();
			controller = null;
		});
		const createController = (): CharacterSelectionControllerImpl => {
			const instance = Alpine.reactive(
				new CharacterSelectionControllerImpl(context, (message, title) => {
					context.notifications.error(message, { title });
				}),
			);
			controller = instance;
			const state = context.screens.current?.data;
			if (state !== undefined) instance.applyState(state as CharacterSelectionPayload);
			return instance;
		};
		context.keyboard.subscribe('Enter', () => controller?.execute(), {
			when: () => context.screens.current?.id === 'character-selection' && context.overlays.current === null,
		});
		for (const [key, direction] of [
			['ArrowLeft', -1],
			['ArrowRight', 1],
		] as const) {
			context.keyboard.subscribe(key, () => controller?.stepCharacter(direction), {
				allowInteractiveElement: true,
				when: () =>
					context.screens.current?.id === 'character-selection' && context.overlays.current === null && !controller?.genderSelectionOpen,
			});
		}
		context.keyboard.subscribe(
			'Escape',
			() => {
				if (!controller?.genderSelectionOpen) return false;
				controller.cancelCreation();
			},
			{
				priority: 10,
				allowInteractiveElement: true,
				when: () => context.screens.current?.id === 'character-selection',
			},
		);

		context.screens.register({
			id: 'character-selection',
			title: 'ВИБІР ПЕРСОНАЖА',
			template,
			onState: (state) => controller?.applyState(state as CharacterSelectionPayload),
			onClose: () => {
				controller?.destroy();
				controller = null;
			},
		});

		context.data('characterSelection', createController);
	},
};
