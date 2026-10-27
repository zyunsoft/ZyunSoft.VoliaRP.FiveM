import Alpine from 'alpinejs';
import { renderTotpQr, totpSecret } from '../../core/auth/totp-qr';
import type { UiModule, UiModuleContext } from '../../core/ui-module';
import template from './two-factor.njk?template';

type Mode = 'setup' | 'verify' | 'disable';
interface Status {
	enabled: boolean;
	verified: boolean;
	available: boolean;
	pending: boolean;
}
export interface TwoFactorStore {
	enabled: boolean;
	available: boolean;
	loaded: boolean;
	busy: boolean;
	pending: boolean;
	allowBackground: boolean;
	mode: Mode;
	code: string;
	qr: string;
	secret: string;
	error: string;
	refresh(): Promise<Status | null>;
	setup(): Promise<void>;
	disable(): void;
	authorize(): Promise<boolean>;
	submit(): Promise<void>;
	close(): void;
}
export const getTwoFactor = (): TwoFactorStore => Alpine.store('twoFactor') as TwoFactorStore;

export const twoFactorModule: UiModule = {
	id: 'two-factor',
	register(context: UiModuleContext) {
		let generation = 0;
		let resolveAuthorization: ((value: boolean) => void) | null = null;
		let authorization: Promise<boolean> | null = null;
		let open = false;
		const clear = () => {
			generation += 1;
			const store = getTwoFactor();
			const wasSetup = store.mode === 'setup';
			const wasBusy = store.busy;
			store.code = '';
			store.qr = '';
			store.secret = '';
			store.error = '';
			store.busy = false;
			store.allowBackground = false;
			if (wasSetup && !wasBusy && context.nui.isGame) void context.nui.post('two-factor-cancel').catch(() => {});
			const resolve = resolveAuthorization;
			resolveAuthorization = null;
			authorization = null;
			resolve?.(false);
		};
		const show = (mode: Mode): boolean => {
			const store = getTwoFactor();
			store.mode = mode;
			store.code = '';
			store.error = '';
			store.qr = '';
			store.secret = '';
			return context.overlays.open('two-factor') !== null;
		};
		const store: TwoFactorStore = {
			enabled: false,
			available: false,
			loaded: false,
			busy: false,
			pending: false,
			allowBackground: false,
			mode: 'verify',
			code: '',
			qr: '',
			secret: '',
			error: '',
			async refresh() {
				if (!context.nui.isGame) return null;
				try {
					const result = await context.nui.post<Status>('two-factor-status');
					if (!result.ok) return null;
					this.enabled = result.enabled === true;
					this.available = result.available === true;
					this.pending = result.pending === true;
					this.loaded = true;
					return { enabled: this.enabled, available: this.available, pending: this.pending, verified: result.verified === true };
				} catch {
					return null;
				}
			},
			async setup() {
				if (this.busy || !show('setup')) return;
				const version = ++generation;
				this.busy = true;
				const timer = setTimeout(() => {
					if (version === generation) this.allowBackground = true;
				}, 8000);
				try {
					const result = await context.nui.post<{ uri?: string }>('two-factor-enroll');
					if (version !== generation) return;
					if (!result.ok || !result.uri) {
						this.error = result.error ?? 'Не вдалося підготувати налаштування.';
						return;
					}
					this.secret = totpSecret(result.uri);
					let qr: string;
					try {
						qr = await renderTotpQr(result.uri);
					} catch {
						if (version === generation) this.error = 'Не вдалося створити QR-код. Введіть ключ вручну.';
						return;
					}
					if (version !== generation) return;
					this.qr = qr;
				} catch {
					if (version === generation) this.error = 'Не вдалося підготувати налаштування. Спробуйте ще раз.';
				} finally {
					clearTimeout(timer);
					if (version === generation) this.busy = false;
				}
			},
			disable() {
				if (!this.busy) show('disable');
			},
			async authorize() {
				if (authorization) return authorization;
				const status = await this.refresh();
				if (!status) return false;
				if (status.pending) {
					context.notifications.warning('Збереження налаштування ще триває. Спробуйте пізніше.');
					return false;
				}
				if (!status.enabled || status.verified) return true;
				if (!status.available) {
					context.notifications.error('Перевірка недоступна. Зверніться до адміністратора.');
					return false;
				}
				if (authorization) return authorization;
				if (!show('verify')) return false;
				authorization = new Promise<boolean>((resolve) => {
					resolveAuthorization = resolve;
				});
				return authorization;
			},
			async submit() {
				if (this.busy || !/^\d{6}$/.test(this.code) || (this.mode === 'setup' && !this.secret)) return;
				const version = generation;
				const mode = this.mode;
				this.busy = true;
				this.error = '';
				const timer = setTimeout(() => {
					if (version === generation) this.allowBackground = true;
				}, 8000);
				try {
					const endpoint = mode === 'setup' ? 'two-factor-confirm' : mode === 'disable' ? 'two-factor-disable' : 'two-factor-verify';
					const code = this.code;
					let result = await context.nui.post(endpoint, { code });
					while (result.pending && version === generation) {
						result = await context.nui.post(endpoint, { code });
					}
					if (version !== generation) return;
					this.code = '';
					if (!result.ok) {
						this.error = result.error ?? 'Не вдалося підтвердити код.';
						return;
					}
					if (mode === 'setup') this.enabled = true;
					if (mode === 'disable') this.enabled = false;
					const resolve = resolveAuthorization;
					resolveAuthorization = null;
					authorization = null;
					resolve?.(true);
					context.overlays.closeByDefinition('two-factor');
					if (mode !== 'verify')
						context.notifications.success(
							mode === 'setup' ? 'Двофакторну автентифікацію увімкнено.' : 'Двофакторну автентифікацію вимкнено.',
						);
				} catch {
					if (version === generation) this.error = 'Не вдалося виконати запит. Спробуйте ще раз.';
				} finally {
					clearTimeout(timer);
					if (version === generation) this.busy = false;
				}
			},
			close() {
				if (this.busy && !this.allowBackground) return;
				if (this.busy) context.notifications.warning('Запит ще виконується. Перевірте стан двофакторного захисту пізніше.');
				context.overlays.closeByDefinition('two-factor');
			},
		};
		context.store('twoFactor', store);
		context.overlays.register({
			id: 'two-factor',
			template,
			presentation: 'dialog',
			allowOverExclusive: true,
			focus: true,
			hudVisibility: 'all',
			closeOnBackdrop: false,
			closeOnEscape: false,
		});
		context.keyboard.subscribe('Escape', () => getTwoFactor().close(), {
			priority: 100,
			allowInteractiveElement: true,
			when: () => context.overlays.current?.definitionId === 'two-factor',
		});
		context.overlays.subscribe((overlays) => {
			const next = overlays.some((overlay) => overlay.definitionId === 'two-factor');
			if (open && !next) clear();
			open = next;
		});
		context.scope.own(() => {
			if (open) clear();
		});
	},
};
