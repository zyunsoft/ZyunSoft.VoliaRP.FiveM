// Clothing types are domain slots (not GTA component indices).
export const clothingSlots = [
	['mask', 'Маска', 'venetian-mask'],
	['upperBody', 'Торс', 'person-standing'],
	['trousers', 'Штани', 'columns-2'],
	['backpack', 'Рюкзак', 'backpack'],
	['footwear', 'Взуття', 'footprints'],
	['neckAccessory', 'Шия', 'gem'],
	['undershirt', 'Нижній шар', 'shirt'],
	['bodyArmor', 'Бронежилет', 'shield'],
	['decal', 'Нашивка', 'badge'],
	['top', 'Верхній одяг', 'shirt'],
	['hat', 'Головний убір', 'hard-hat'],
	['glasses', 'Окуляри', 'glasses'],
	['earrings', 'Сережки', 'circle'],
	['watch', 'Годинник', 'watch'],
	['bracelet', 'Браслет', 'circle-dot'],
] as const;

type RecordValue = Record<string, unknown>;
const record = (value: unknown): RecordValue | null =>
	typeof value === 'object' && value !== null && !Array.isArray(value) ? (value as RecordValue) : null;
const text = (value: unknown): string => (typeof value === 'string' ? value : '');
const integer = (value: unknown): value is number => typeof value === 'number' && Number.isSafeInteger(value) && value >= 0;
export const formatWeight = (grams: number): string =>
	`${new Intl.NumberFormat('uk', { maximumFractionDigits: 2 }).format(grams / 1000)} кг`;

export interface InventoryItemView {
	name: string;
	image: string | null;
	icon: string;
	code: string;
	quantity: number;
	weight: string;
	description: string;
}
export interface InventorySlotView {
	key: string;
	label: string;
	location: string;
	number: string;
	icon: string;
	item: InventoryItemView | null;
	locked: boolean;
}
export interface InventoryView {
	characterId: string;
	name: string;
	outfitName: string;
	weight: string;
	bagName: string;
	bagWeight: string;
	capacity: number;
	bagLoad: number;
	clothing: InventorySlotView[];
	clothingGroups: { label: string; slots: InventorySlotView[] }[];
	special: InventorySlotView[];
	hands: InventorySlotView[];
	pockets: InventorySlotView[];
	hot: InventorySlotView[];
	backpack: InventorySlotView[];
}
const itemImages = import.meta.glob<string>('../../images/inventory/*.{webp,png,jpg}', { eager: true, query: '?url', import: 'default' });
const itemImage = (code: string): string | null =>
	Object.entries(itemImages).find(
		([path]) =>
			path
				.split('/')
				.at(-1)
				?.replace(/\.[^.]+$/, '') === code,
	)?.[1] ?? null;

const emptySlot = (key: string, label: string, location: string, number = '', icon = 'circle-dot'): InventorySlotView => ({
	key,
	label,
	location,
	number,
	icon,
	item: null,
	locked: false,
});

function itemView(value: unknown): InventoryItemView | null {
	if (value == null) return null;
	const item = record(value);
	if (!item || !integer(item.quantity) || item.quantity === 0 || !integer(item.weightGrams) || !text(item.kind) || !text(item.id))
		throw new Error('Некоректні дані предмета.');
	const clothing = typeof item.clothingType === 'number' ? clothingSlots[item.clothingType - 1] : undefined;
	const names: Record<string, [string, string]> = {
		backpack: ['Рюкзак', 'backpack'],
		outfit: ['Комплект одягу', 'shirt'],
		lens: ['Лінзи', 'scan-eye'],
	};
	const [name, icon] = clothing ? [clothing[1], clothing[2]] : (names[text(item.kind)] ?? ['Предмет', 'package']);
	return {
		image: itemImage(text(item.code)),
		name: text(item.name) || name,
		icon,
		code: text(item.code),
		quantity: item.quantity,
		weight: formatWeight(item.weightGrams),
		description: clothing ? 'Частина одягу персонажа.' : name,
	};
}
function slots(value: unknown, count: number, location: string): InventorySlotView[] {
	if (!Array.isArray(value) || value.length !== count) throw new Error('Некоректні комірки інвентаря.');
	const seen = new Set<number>();
	return value.map((raw, index) => {
		const entry = record(raw);
		if (!entry || !integer(entry.slot) || seen.has(entry.slot)) throw new Error('Некоректний номер комірки.');
		seen.add(entry.slot);
		const slot = emptySlot(`${location}:${entry.slot}`, `Комірка ${index + 1}`, location, String(index + 1));
		slot.item = itemView(entry.item);
		return slot;
	});
}
export function inventoryView(value: unknown): InventoryView {
	const state = record(value),
		inventory = record(state?.inventory),
		outfit = record(state?.outfit);
	if (!state || !text(state.characterId) || !inventory || !outfit || !integer(inventory.weightGrams))
		throw new Error('Не вдалося прочитати інвентар.');
	const special = [
		['lens', 'Лінзи', 'scan-eye'],
		['equippedItem', 'У руках', 'hand'],
		['backpack', 'Рюкзак', 'backpack'],
	].map(([field, label, icon]) => {
		const slot = emptySlot(`special:${field}`, label!, 'Спорядження', '', icon!);
		const entry = inventory[field!];
		if (entry != null && !record(entry)) throw new Error('Некоректне спорядження.');
		slot.item = itemView(record(entry)?.item);
		return slot;
	});
	const bag = record(record(inventory.backpack)?.item);
	const capacity = bag?.slotCount ?? 0;
	if (!integer(capacity) || capacity > 1000 || (bag && (capacity === 0 || bag.kind !== 'backpack' || !integer(bag.maximumWeightGrams))))
		throw new Error('Некоректна місткість рюкзака.');
	const backpack = bag ? slots(bag.slots, capacity, 'Рюкзак') : [];
	const contentsWeight =
		bag && Array.isArray(bag.slots)
			? bag.slots.reduce((total, entry) => total + ((record(record(entry)?.item)?.weightGrams as number) ?? 0), 0)
			: 0;
	const clothing = clothingSlots
		.filter(([field]) => field !== 'backpack')
		.map(([field, label, icon]) => {
			const slot = emptySlot(`outfit:${field}`, label, 'Одяг', '', icon);
			const code = text(outfit[`${field}Code`]);
			if (code)
				slot.item = { name: label, image: itemImage(code), icon, code, quantity: 1, weight: '', description: 'Одягнено на персонажа.' };
			return slot;
		});
	const group = (fields: string[]) => fields.map((field) => clothing.find((slot) => slot.key === `outfit:${field}`)!);
	return {
		characterId: text(state.characterId),
		name: [text(state.firstName), text(state.lastName)].filter(Boolean).join(' '),
		outfitName: text(outfit.name) || 'Комплект одягу',
		weight: formatWeight(inventory.weightGrams),
		bagName: bag
			? `${({ 1: 'Підсумок', 2: 'Рюкзак', 3: 'Сумка' } as Record<number, string>)[Number(bag.backpackType)] ?? 'Рюкзак'} · ${capacity}`
			: 'Рюкзак не вдягнено',
		bagWeight: bag
			? `${formatWeight(contentsWeight)} / ${formatWeight(bag.maximumWeightGrams as number)}`
			: 'Одягніть рюкзак, щоб переглянути його вміст.',
		capacity,
		bagLoad: bag && (bag.maximumWeightGrams as number) > 0 ? Math.min(100, (contentsWeight / (bag.maximumWeightGrams as number)) * 100) : 0,
		clothing,
		clothingGroups: [
			{ label: 'Одяг', slots: group(['hat', 'mask', 'upperBody', 'top', 'undershirt', 'bodyArmor', 'trousers', 'footwear']) },
			{ label: 'Аксесуари', slots: group(['glasses', 'earrings', 'neckAccessory', 'watch', 'bracelet', 'decal']) },
		],
		special: special.filter((slot) => slot.key !== 'special:equippedItem'),
		hands: special.filter((slot) => slot.key === 'special:equippedItem'),
		pockets: slots(inventory.pockets, 10, 'Кишені'),
		hot: slots(inventory.hotSlots, 5, 'Швидкий доступ'),
		backpack,
	};
}
