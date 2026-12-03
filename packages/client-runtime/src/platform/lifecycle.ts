export interface Lifecycle {
  isActive(): boolean;
  subscribe(listener: () => void): () => void;
}
