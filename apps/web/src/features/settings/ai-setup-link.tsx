import { Link } from "@tanstack/react-router";

export function AiSetupLink() {
  return (
    <Link to="/settings" search={{ section: "ai" }} className="font-medium underline">
      Preparar IA
    </Link>
  );
}
