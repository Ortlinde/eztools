# Refactoring Guide

## When to Refactor
Refactor only when the user asks, or when it falls within the scope of the current change. Do not refactor unrelated code on your own initiative.

**Triggers from Rules:** within that scope, refactor when a file, method, parameter list, duplication, or if/else chain reaches the Warning or Blocking tier of the size table in `my-base-rules` (the only place the numbers live):
- **File length**: sign of too many responsibilities.
- **Method length**: sign of mixed abstraction levels.
- **Parameter count**: sign of missing data structure.
- **Duplicated code**: the same logic in several places.

## Strategies

### 1. Extract Method (Reduce Method Length)
Isolate specific logic blocks into their own methods with descriptive names.

**Before (Mixed levels of abstraction):**
```csharp
public void UpdatePlayer()
{
	if (Input.GetKeyDown(KeyCode.Space))
	{
		Jump();
	}

	transform.position += _velocity * Time.deltaTime;

	if (transform.position.y < -10)
	{
		Die();
	}
}
```

**After (Composed Method):**
```csharp
public void UpdatePlayer()
{
	HandleInput();
	Move();
	CheckBounds();
}
```

### 2. Extract Class (Reduce File Length)
When a class does too much (God Object), identify subsets of data and methods that belong together.

**Steps:**
1. Identify a cohesive group of fields/methods (e.g., all `Health`, `Armor`, `Damage` related code).
2. Create a new class (e.g., `HealthSystem`).
3. Move fields and methods to the new class.
4. Add a reference to the new class in the original class.
5. Update references to use the new class.

### 3. Introduce Parameter Object (Reduce Parameter Count)
When a method takes many parameters, they likely belong to a single concept.

**Before:**
```csharp
public void CreateLevel(int width, int height, int seed, float difficulty, string biome)
```

**After:**
```csharp
public class LevelConfig
{
	public int Width;
	public int Height;
	public int Seed;
	public float Difficulty;
	public string Biome;
}

public void CreateLevel(LevelConfig config)
```

### 4. Replace Conditional with Polymorphism
See [Architecture Patterns](architecture-patterns.md).

## Refactoring Workflow

1. **Verify Tests**: Ensure current behavior is correct (ideally with tests).
2. **Apply Refactoring**: Make the structural change.
3. **Verify**: Ensure behavior hasn't changed.
4. **Commit**: follow the project's Version control setting in CLAUDE.md: a git commit message, or a P4 changelist description, for example "Refactor: extracted HealthSystem from Player".

## Legacy Code Tips

- **Pinning Tests**: Before refactoring complex legacy code, suggest a "characterization test" that captures the current (even if buggy) behavior to ensure you don't break it accidentally. Write it only after the user agrees.
- **Sprout Method**: When adding a feature to a messy class, write the new code as a fresh, clean method (or class) and call it, rather than inserting it into the existing mess.
