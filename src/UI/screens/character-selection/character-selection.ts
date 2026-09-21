import Alpine from 'alpinejs';

import template from './character-selection.njk?template';
import type { UiModule, UiModuleContext } from '../../core/ui-module';

interface CharacterPosition {
	positionX: number;
	positionY: number;
	positionZ: number;
}

export interface CharacterSelectionCharacter extends CharacterPosition {
	itemInstanceId: string | number;
	status: number;
	firstName: string;
	lastName: string;
	gender: number;
}

interface CharacterSelectionPayload {
	characters: CharacterSelectionCharacter[];
	selectedCharacterId: string | number | null;
}

interface CharacterSelectionController {
	characters: CharacterSelectionCharacter[];
	selectedCharacterId: string | number | null;
	pendingCharacterId: string | number | null;

	fullName(character: CharacterSelectionCharacter): string;
	entryDescription(character: CharacterSelectionCharacter | null): string;
	characterTitle(character: CharacterSelectionCharacter | null): string;
	isCreated(character: CharacterSelectionCharacter | null): boolean;
	genderLabel(character: CharacterSelectionCharacter | null): string;
	canPlay(character: CharacterSelectionCharacter): boolean;
	canEdit(character: CharacterSelectionCharacter): boolean;
	actionLabel(character: CharacterSelectionCharacter | null): string;
	slots(): Array<CharacterSelectionCharacter | null>;
	isSelected(character: CharacterSelectionCharacter | null): boolean;
	slotClass(character: CharacterSelectionCharacter | null): string;
	isAvailableSlot(index: number): boolean;
	slotLabel(character: CharacterSelectionCharacter | null, index: number): string;
	selectSlot(character: CharacterSelectionCharacter | null, index: number): void;
	execute(): void;
	play(): void;
	edit(): void;
	create(): void;
}

const getCharacterId = (character: CharacterSelectionCharacter): string => String(character.itemInstanceId);

const postNui = (endpoint: string, payload: unknown = {}): void => {
	if (typeof GetParentResourceName !== 'function') {
		return;
	}

	void fetch(`https://${GetParentResourceName()}/${endpoint}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json' },
		body: JSON.stringify(payload),
	});
};

class CharacterSelectionControllerImpl implements CharacterSelectionController {
	characters: CharacterSelectionCharacter[] = [];
	selectedCharacterId: string | number | null = null;
	pendingCharacterId: string | number | null = null;

	get selectedCharacter(): CharacterSelectionCharacter | null {
		if (this.selectedCharacterId === null) {
			return null;
		}

		return this.characters.find((character) => getCharacterId(character) === String(this.selectedCharacterId)) ?? null;
	}

	fullName(character: CharacterSelectionCharacter): string {
		return `${character.firstName} ${character.lastName}`.trim();
	}

	entryDescription(character: CharacterSelectionCharacter | null): string {
		if (character === null) {
			return 'Створіть першого персонажа, щоб почати гру на Volia RP.';
		}

		if (character.status === 1) {
			return 'Створіть зовнішність та основні дані, щоб розпочати гру.';
		}

		return character.status === 2
			? 'Завершіть редагування персонажа перед входом у гру.'
			: 'Підтвердіть вибір, щоб увійти на сервер за цим персонажем.';
	}

	characterTitle(character: CharacterSelectionCharacter | null): string {
		return this.isCreated(character) && character !== null ? this.fullName(character) : 'Новий персонаж';
	}

	isCreated(character: CharacterSelectionCharacter | null): boolean {
		return character?.status === 3;
	}

	genderLabel(character: CharacterSelectionCharacter | null): string {
		if (character === null) {
			return 'Не вказано';
		}

		return character.gender === 2 ? 'Жіноча' : 'Чоловіча';
	}

	canPlay(character: CharacterSelectionCharacter): boolean {
		return character.status === 3 && this.pendingCharacterId === null;
	}

	canEdit(character: CharacterSelectionCharacter): boolean {
		return (character.status === 1 || character.status === 2) && this.pendingCharacterId === null;
	}

	actionLabel(character: CharacterSelectionCharacter | null): string {
		if (character === null) {
			return 'Створити персонажа';
		}

		if (character?.status === 1) {
			return 'Створити персонажа';
		}

		return character.status === 2 ? 'Продовжити редагування' : 'Почати грати';
	}

	slots(): Array<CharacterSelectionCharacter | null> {
		const slotCount = Math.max(7, this.characters.length + 1);
		return Array.from({ length: slotCount }, (_, index) => this.characters[index] ?? null);
	}

	isSelected(character: CharacterSelectionCharacter | null): boolean {
		return character !== null && getCharacterId(character) === String(this.selectedCharacterId);
	}

	slotClass(character: CharacterSelectionCharacter | null): string {
		if (this.isSelected(character)) {
			return 'border-t-[#5ee9b5]';
		}

		return character === null ? 'text-[#5ee9b5]' : '';
	}

	isAvailableSlot(index: number): boolean {
		return index <= this.characters.length;
	}

	slotLabel(character: CharacterSelectionCharacter | null, index: number): string {
		if (character !== null) {
			return `Персонаж ${index + 1}: ${this.characterTitle(character)}`;
		}

		return this.isAvailableSlot(index) ? 'Створити персонажа' : `Порожній слот ${index + 1}`;
	}

	selectSlot(character: CharacterSelectionCharacter | null, index: number): void {
		if (this.pendingCharacterId !== null || !this.isAvailableSlot(index)) {
			return;
		}

		if (character === null) {
			this.create();
			return;
		}

		if (this.isSelected(character)) {
			return;
		}

		this.pendingCharacterId = character.itemInstanceId;
		postNui('character-selection-preview', { characterId: getCharacterId(character) });
	}

	execute(): void {
		if (this.characters.length === 0) {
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

		postNui('character-selection-play', { characterId: getCharacterId(this.selectedCharacter) });
	}

	edit(): void {
		if (this.selectedCharacter === null || !this.canEdit(this.selectedCharacter)) {
			return;
		}

		const endpoint = this.selectedCharacter.status === 1 ? 'character-selection-continue' : 'character-selection-edit';
		postNui(endpoint, { characterId: getCharacterId(this.selectedCharacter) });
	}

	create(): void {
		postNui('character-selection-create');
	}

	open(payload: CharacterSelectionPayload): void {
		this.characters = payload.characters ?? [];
		const selectedCharacter = this.characters.find((character) => getCharacterId(character) === String(payload.selectedCharacterId));
		this.selectedCharacterId = selectedCharacter?.itemInstanceId ?? this.characters[0]?.itemInstanceId ?? null;
		this.pendingCharacterId = null;
	}

	previewed(character: CharacterSelectionCharacter): void {
		this.selectedCharacterId = character.itemInstanceId;
		this.pendingCharacterId = null;
	}
}

export const characterSelectionModule: UiModule = {
	id: 'character-selection',
	register(context: UiModuleContext): void {
		const controller = new CharacterSelectionControllerImpl();
		context.keyboard.subscribe('Enter', () => controller.execute(), { when: () => context.screens.current?.id === 'character-selection' });

		context.screens.register({
			id: 'character-selection',
			template,
		});

		Alpine.data('characterSelection', () => controller);

		window.addEventListener('message', (event: MessageEvent<{ type?: string; payload?: unknown }>) => {
			if (event.data?.type === 'character-selection:open') {
				controller.open(event.data.payload as CharacterSelectionPayload);
				context.screens.activate('character-selection');
				return;
			}

			if (event.data?.type === 'character-selection:previewed') {
				controller.previewed(event.data.payload as CharacterSelectionCharacter);
				return;
			}

			if (event.data?.type === 'character-selection:error') {
				controller.pendingCharacterId = null;
				context.notifications.error((event.data.payload as { message?: string })?.message ?? 'Не вдалося підготувати персонажа.', {
					title: 'Персонаж',
				});
				return;
			}

			if (event.data?.type === 'character-selection:activated') {
				context.screens.deactivate();
				return;
			}

			if (event.data?.type === 'character-selection:editing') {
				context.notifications.warning('Редактор персонажа буде доступний у наступному етапі.', {
					title: 'Редагування персонажа',
				});
				return;
			}

			if (event.data?.type === 'character-selection:creating') {
				context.notifications.warning('Редактор персонажа буде доступний у наступному етапі.', {
					title: 'Створення персонажа',
				});
			}
		});

		queueMicrotask(() => postNui('character-selection-ready'));
	},
};

declare function GetParentResourceName(): string;
