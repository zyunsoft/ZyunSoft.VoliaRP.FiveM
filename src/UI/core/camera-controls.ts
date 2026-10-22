export type CameraKeyboardAction =
	'left' | 'right' | 'up' | 'down' | 'pan-up' | 'pan-down' | 'zoom-in' | 'zoom-out' | 'toggle-focus' | 'reset';

interface CameraControlsOptions {
	initialFocus: string;
	focusCycle: string[];
	canControl: () => boolean;
	onFocus: (focus: string) => void;
	onOrbit: (deltaX: number, deltaY: number) => void;
	onPanVertical?: (delta: number) => void;
	onZoom: (delta: number) => void;
	onReset: () => void;
}

interface CameraDragState {
	pointerId: number;
	clientX: number;
	clientY: number;
}

export class CameraControls {
	activeFocus: string;
	private cameraDrag: CameraDragState | null = null;
	private pendingOrbitDelta = 0;
	private pendingOrbitVerticalDelta = 0;
	private orbitFrame: number | null = null;

	constructor(private readonly options: CameraControlsOptions) {
		this.activeFocus = options.initialFocus;
	}

	focus(target: string): void {
		this.activeFocus = target;
		this.options.onFocus(target);
	}

	rememberFocus(target: string): void {
		this.activeFocus = target;
	}

	navigateWithKey(event: KeyboardEvent, action: CameraKeyboardAction): boolean {
		const target = event.target;
		if (
			!this.options.canControl() ||
			(target instanceof HTMLElement &&
				target.closest('[data-camera-control], [data-slider-action]') === null &&
				target.closest('button, input, textarea, select, a, [contenteditable="true"]') !== null)
		) {
			return false;
		}

		if (action === 'toggle-focus') {
			const index = this.options.focusCycle.indexOf(this.activeFocus);
			this.focus(this.options.focusCycle[(index + 1 + this.options.focusCycle.length) % this.options.focusCycle.length]!);
			return true;
		}
		if (action === 'reset') {
			this.activeFocus = this.options.initialFocus;
			this.options.onReset();
			return true;
		}
		if (action === 'zoom-in' || action === 'zoom-out') {
			this.options.onZoom(action === 'zoom-out' ? 1 : -1);
			return true;
		}
		if (action === 'pan-up' || action === 'pan-down') {
			if (this.options.onPanVertical === undefined) return false;
			this.options.onPanVertical(action === 'pan-up' ? 0.1 : -0.1);
			return true;
		}

		const movement = {
			left: { deltaX: -20, deltaY: 0 },
			right: { deltaX: 20, deltaY: 0 },
			up: { deltaX: 0, deltaY: -20 },
			down: { deltaX: 0, deltaY: 20 },
		}[action];
		this.options.onOrbit(movement.deltaX, movement.deltaY);
		return true;
	}

	startDrag(event: PointerEvent): void {
		if (event.button !== 0) return;
		this.cameraDrag = { pointerId: event.pointerId, clientX: event.clientX, clientY: event.clientY };
		(event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
	}

	moveDrag(event: PointerEvent): void {
		if (this.cameraDrag?.pointerId !== event.pointerId) return;
		const deltaX = event.clientX - this.cameraDrag.clientX;
		const deltaY = event.clientY - this.cameraDrag.clientY;
		this.cameraDrag.clientX = event.clientX;
		this.cameraDrag.clientY = event.clientY;
		if (deltaX === 0 && deltaY === 0) return;
		this.pendingOrbitDelta += deltaX;
		this.pendingOrbitVerticalDelta += deltaY;
		if (this.orbitFrame !== null) return;
		this.orbitFrame = requestAnimationFrame(() => {
			this.orbitFrame = null;
			const pendingDelta = this.pendingOrbitDelta;
			const pendingVerticalDelta = this.pendingOrbitVerticalDelta;
			this.pendingOrbitDelta = 0;
			this.pendingOrbitVerticalDelta = 0;
			if (pendingDelta !== 0 || pendingVerticalDelta !== 0) this.options.onOrbit(pendingDelta, pendingVerticalDelta);
		});
	}

	endDrag(event: PointerEvent): void {
		if (this.cameraDrag?.pointerId === event.pointerId) this.cameraDrag = null;
	}

	zoomWithWheel(event: WheelEvent): void {
		event.preventDefault();
		this.options.onZoom(Math.max(-1, Math.min(1, event.deltaY / 100)));
	}

	cancelPendingMotion(): void {
		if (this.orbitFrame !== null) cancelAnimationFrame(this.orbitFrame);
		this.orbitFrame = null;
		this.pendingOrbitDelta = 0;
		this.pendingOrbitVerticalDelta = 0;
		this.cameraDrag = null;
	}

	destroy(): void {
		this.cancelPendingMotion();
	}
}
