name: Feature
labels: [type:feature]
body:
  - type: textarea
    attributes:
      label: User story
      description: As a <role>, I want <capability> so that <benefit>.
  - type: textarea
    attributes:
      label: Acceptance criteria
      description: Gherkin-style Given/When/Then
  - type: dropdown
    attributes:
      label: Area
      options: [combat, inventory, map, ui, content, audio, build]
  - type: input
    attributes:
      label: Estimate
      description: S | M | L