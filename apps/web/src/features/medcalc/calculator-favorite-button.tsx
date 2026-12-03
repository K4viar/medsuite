import { toggleFavorite } from "@medsuite/medcalc-ui";
import { Star } from "lucide-react";
import { Button } from "../../components/ui/primitives";

export function CalculatorFavoriteButton({
  entryKey,
  favorite,
  name,
}: {
  entryKey: string;
  favorite: boolean;
  name: string;
}) {
  return (
    <Button
      type="button"
      variant="ghost"
      aria-label={`Favoritar ${name}`}
      aria-pressed={favorite}
      onClick={() => void toggleFavorite(entryKey)}
      className="w-11 px-0 aria-pressed:text-amber-700 dark:aria-pressed:text-amber-300"
    >
      <Star size={18} aria-hidden="true" fill={favorite ? "currentColor" : "none"} />
    </Button>
  );
}
