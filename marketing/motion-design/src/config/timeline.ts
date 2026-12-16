import raw from './timeline.json';

/** Nom des huit scènes, dans l'ordre. */
export type SceneName = keyof typeof raw.scenes;

export const SCENE_ORDER: SceneName[] = ['hook', 'reveal', 'sale', 'stock', 'cash', 'receipt', 'offline', 'cta'];

export const FPS = raw.fps;
export const DURATION = raw.durationInFrames;
export const BEAT = raw.beatFrames;
/** Durée de recouvrement : la scène suivante se dévoile par-dessus la précédente. */
export const TRANSITION = raw.transitionFrames;

export const scenes = raw.scenes;
export const actions = raw.actions;

/** Image absolue d'une action relative à sa scène. */
export const abs = (scene: SceneName, local: number): number => raw.scenes[scene].from + local;
