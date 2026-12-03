import type { Dispatch, SetStateAction } from "react";
import {
  createTemplateSection,
  moveTemplateSection,
  updateTemplateSection,
  type TemplateSection,
} from "@medsuite/client-runtime/template-sections";
import { Action, ActionRow, Field, Message, Section } from "../ui";

export function TemplateSections({
  sections,
  change,
  newKey,
}: {
  sections: TemplateSection[];
  change: Dispatch<SetStateAction<TemplateSection[]>>;
  newKey: () => string;
}) {
  return (
    <Section title="Seções do documento">
      <Message muted>
        Edite e organize cada seção. Ao alterar seu texto, ela será salva como parágrafos; as demais
        seções manterão a formatação original.
      </Message>
      {sections.map((section, index) => (
        <Section key={section.key} title={`Seção ${index + 1}`}>
          <Field
            label={`Título da seção ${index + 1}`}
            value={section.title}
            maxLength={200}
            onChangeText={(title) =>
              change((current) => updateTemplateSection(current, section.key, { title }))
            }
          />
          <Field
            label={`Texto da seção ${index + 1}`}
            value={section.body}
            maxLength={12000}
            multiline
            onChangeText={(body) =>
              change((current) => updateTemplateSection(current, section.key, { body }))
            }
          />
          <ActionRow>
            <Action
              secondary
              label={`Subir seção ${index + 1}`}
              disabled={index === 0}
              onPress={() => change((current) => moveTemplateSection(current, section.key, -1))}
            />
            <Action
              secondary
              label={`Descer seção ${index + 1}`}
              disabled={index === sections.length - 1}
              onPress={() => change((current) => moveTemplateSection(current, section.key, 1))}
            />
            <Action
              secondary
              icon="trash-2"
              label={`Remover seção ${index + 1}`}
              disabled={sections.length === 1}
              onPress={() =>
                change((current) => current.filter((item) => item.key !== section.key))
              }
            />
          </ActionRow>
        </Section>
      ))}
      <Action
        secondary
        icon="plus"
        label="Adicionar seção"
        onPress={() => change((current) => [...current, createTemplateSection(newKey())])}
      />
      <Section title="Prévia do modelo">
        {sections.map((section, index) => (
          <Section key={section.key} title={section.title || `Seção ${index + 1}`}>
            <Message muted={!section.body.trim()}>
              {section.body.trim() ? section.body : "Seção sem texto inicial."}
            </Message>
          </Section>
        ))}
      </Section>
    </Section>
  );
}
