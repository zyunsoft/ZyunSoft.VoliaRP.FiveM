import Alpine from 'alpinejs';

import template from './character-selection.njk?template';
import type { UiModule, UiModuleContext } from '../../core/ui-module';

export interface CharacterSelectionCharacter {
	itemInstanceId: string | number;
	status: number;
	firstName: string;
	lastName: string;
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
	slotClass(character: CharacterSelectionCharacter): string;
	slotLabel(character: CharacterSelectionCharacter, index: number): string;
	selectSlot(character: CharacterSelectionCharacter): void;
	execute(): void;
	play(): void;
	edit(): void;
	create(): void;
	confirmCreationGender(gender: 1 | 2): void;
	cancelCreation(): void;
}

const getCharacterId = (character: CharacterSelectionCharacter): string => String(character.itemInstanceId);

const postNui = (endpoint: string, payload: unknown = {}): Promise<void> | null => {
	if (typeof GetParentResourceName !== 'function') {
		return null;
	}

	return fetch(`https://${GetParentResourceName()}/${endpoint}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(payload),
	}).then(async (response) => {
		if (!response.ok) throw new Error(`NUI request failed: ${endpoint}`);
		const result = (await response.json()) as { ok?: boolean };
		if (result.ok === false) throw new Error(`NUI request rejected: ${endpoint}`);
	});
};

class CharacterSelectionControllerImpl implements CharacterSelectionController {
	characters: CharacterSelectionCharacter[] = [];
	selectedCharacterId: string | number | null = null;
	pendingCharacterId: string | number | null = null;
	pendingPreviewRequestId: number | null = null;
	previewError = false;
	genderSelectionOpen = false;
	private nextPreviewRequestId = 0;

	constructor(
		private readonly context: UiModuleContext,
		private readonly notifyAction: (message: string, title: string) => void,
	) {}

	get selectedCharacter(): CharacterSelectionCharacter | null {
		if (this.selectedCharacterId === null) {
			return null;
		}

		return this.characters.find((character) => getCharacterId(character) === String(this.selectedCharacterId)) ?? null;
	}

	fullName(character: CharacterSelectionCharacter): string {
		return `${character.firstName} ${character.lastName}`.trim();
	}

	canPlay(character: CharacterSelectionCharacter): boolean {
		return character.status === 3 && this.pendingCharacterId === null && !this.context.screens.actionPending;
	}

	canEdit(character: CharacterSelectionCharacter): boolean {
		return (character.status === 1 || character.status === 2) && this.pendingCharacterId === null && !this.context.screens.actionPending;
	}

	actionLabel(character: CharacterSelectionCharacter | null): string {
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

	slotClass(character: CharacterSelectionCharacter): string {
		if (this.isSelected(character)) {
			return 'border-volia/70 bg-volia/10';
		}

		return 'border-white/10 bg-white/[.035] hover:border-white/25 hover:bg-white/[.075]';
	}

	slotLabel(character: CharacterSelectionCharacter, index: number): string {
		return `Персонаж ${index + 1}: ${this.fullName(character)}`;
	}

	selectSlot(character: CharacterSelectionCharacter): void {
		if (this.isSelected(character) && !this.previewError) {
			return;
		}

		this.nextPreviewRequestId += 1;
		this.pendingPreviewRequestId = this.nextPreviewRequestId;
		this.pendingCharacterId = character.itemInstanceId;
		this.previewError = false;
		this.selectedCharacterId = character.itemInstanceId;
		const request = postNui('character-selection-preview', {
			characterId: getCharacterId(character),
			requestId: this.pendingPreviewRequestId,
		});
		void request?.catch(() => {
			if (this.pendingPreviewRequestId !== this.nextPreviewRequestId) return;
			this.pendingCharacterId = null;
			this.pendingPreviewRequestId = null;
			this.previewError = true;
			this.notifyAction('Не вдалося вибрати персонажа. Спробуйте ще раз.', 'Вибір персонажа');
		});
	}

	execute(): void {
		if (this.pendingPreviewRequestId !== null || this.pendingCharacterId !== null) {
			return;
		}
		if (this.context.screens.actionPending) return;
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

		this.requestAction('character-selection-play', { characterId: getCharacterId(this.selectedCharacter) });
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
		this.genderSelectionOpen = false;
		this.requestAction('character-selection-create', { gender });
	}

	cancelCreation(): void {
		this.genderSelectionOpen = false;
	}

	applyState(payload: CharacterSelectionPayload): void {
		this.characters = payload.characters ?? [];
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

		if (payload.previewError === true) {
			this.notifyAction('Не вдалося вибрати персонажа. Спробуйте ще раз.', 'Вибір персонажа');
		}
	}

	private requestAction(endpoint: string, payload: unknown = {}): void {
		if (!this.context.screens.beginAction()) return;

		const request = postNui(endpoint, payload);
		if (request === null) {
			this.context.screens.finishAction();
			return;
		}

		void request.catch(() => {
			this.context.screens.finishAction();
			this.notifyAction('Не вдалося виконати дію. Спробуйте ще раз.', 'Вибір персонажа');
		});
	}
}

export const characterSelectionModule: UiModule = {
	id: 'character-selection',
	register(context: UiModuleContext): void {
		let controller: CharacterSelectionControllerImpl | null = null;
		const createController = (): CharacterSelectionControllerImpl => {
			const instance = Alpine.reactive(
				new CharacterSelectionControllerImpl(context, (message, title) => {
					context.notifications.warning(message, { title });
				}),
			);
			controller = instance;
			const state = context.screens.current?.data;
			if (state !== undefined) instance.applyState(state as CharacterSelectionPayload);
			return instance;
		};
		context.keyboard.subscribe('Enter', () => controller?.execute(), { when: () => context.screens.current?.id === 'character-selection' });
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
			template,
			onState: (state) => controller?.applyState(state as CharacterSelectionPayload),
			onClose: () => {
				controller = null;
			},
		});

		Alpine.data('characterSelection', createController);
	},
};

declare function GetParentResourceName(): string;
