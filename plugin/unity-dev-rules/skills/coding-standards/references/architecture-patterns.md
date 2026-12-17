# Architecture Patterns

## SOLID Principles in Unity

### Single Responsibility Principle (SRP)
Each class should have only one reason to change.

**❌ Violation:**
`PlayerController` handling Input, Movement, Animation, and Audio.

**✅ Solution:**
Split into dedicated components:
- `PlayerInput`: Reads Input System.
- `PlayerMovement`: Handles Rigidbody/Transform logic.
- `PlayerAnimation`: Manages Animator state.
- `PlayerAudio`: Handles SFX.

### Open/Closed Principle (OCP)
Classes should be open for extension but closed for modification.

**❌ Violation:**
The same weapon-type switch is repeated in `Fire`, `Reload`, and `GetAmmoText` of a `Weapon` class, and new weapon types are expected. Adding a Laser weapon means editing every one of those switches.

```csharp
public void Fire()
{
	switch (_type)
	{
		case WeaponType.Gun:
			FireGun();
			break;
		case WeaponType.Bow:
			FireBow();
			break;
	}
}

public void Reload()
{
	switch (_type)
	{
		case WeaponType.Gun:
			ReloadGun();
			break;
		case WeaponType.Bow:
			NockArrow();
			break;
	}
}
```

**✅ Solution:**
Use Polymorphism or Strategy Pattern. A new weapon is a new class; existing code stays untouched.

```csharp
public abstract class WeaponStrategy : ScriptableObject
{
	#region Public Functions
	public abstract void Fire(Transform origin);
	public abstract void Reload();
	#endregion
}
```

A single switch with no expected new variants is not a violation; see "Replacing Complex If/Else Chains".

### Dependency Inversion Principle (DIP)
High-level modules should not depend on low-level modules. Both should depend on abstractions. How strictly to apply it depends on the project's ownership; see "Singleton and Dependency Rules".

**Personal projects:** inject the abstraction instead of reaching for a singleton.

```csharp
public class Player : MonoBehaviour
{
	#region Fields
	private IInventorySystem _inventory;
	#endregion

	#region Public Functions
	public void Init(IInventorySystem inventory)
	{
		_inventory = inventory;
	}
	#endregion
}
```

---

## Replacing Complex If/Else Chains

Apply the minimal-viable principle. A plain `if` or `switch` is fine when no extension is expected, for example at the end of a call chain or inside a factory itself. Replace a conditional with polymorphism or a strategy only when new variants are expected, or when the same branching repeats in several places. Branch-count thresholds and the factory / terminal-dispatch exclusion are in the Size Limits table notes of `my-base-rules`.

### 1. Strategy Pattern
Encapsulate algorithms into separate classes.

**Scenario**: Different enemy movement behaviors that are selected at runtime and expected to grow.

```csharp
public interface IMovementStrategy
{
	Vector3 CalculateMove(Vector3 currentPos, Vector3 targetPos);
}

public class FlyMovement : IMovementStrategy
{
	#region Public Functions
	public Vector3 CalculateMove(Vector3 currentPos, Vector3 targetPos)
	{
		return Vector3.MoveTowards(currentPos, targetPos, 1f);
	}
	#endregion
}

public class WalkMovement : IMovementStrategy
{
	#region Public Functions
	public Vector3 CalculateMove(Vector3 currentPos, Vector3 targetPos)
	{
		targetPos.y = currentPos.y;
		return Vector3.MoveTowards(currentPos, targetPos, 1f);
	}
	#endregion
}

public class Enemy : MonoBehaviour
{
	#region Fields
	private IMovementStrategy _movement;
	private Vector3 _target;
	#endregion

	#region Public Functions
	public void SetStrategy(IMovementStrategy strategy)
	{
		_movement = strategy;
	}
	#endregion

	#region Unity Lifecycle
	private void Update()
	{
		transform.position = _movement.CalculateMove(transform.position, _target);
	}
	#endregion
}
```

### 2. Factory Pattern
Centralize object creation logic. The lookup or branching that selects the product belongs inside the factory and does not need further abstraction.

**Scenario**: Spawning different power-ups based on ID.

```csharp
public class PowerUpFactory
{
	#region Fields
	private Dictionary<string, PowerUp> _prefabs;
	#endregion

	#region Public Functions
	public PowerUp Create(string id)
	{
		if (_prefabs.TryGetValue(id, out var prefab))
		{
			return Object.Instantiate(prefab);
		}

		throw new ArgumentException($"Unknown PowerUp: {id}");
	}
	#endregion
}
```

### 3. State Pattern
Encapsulate state-specific behavior.

**Scenario**: Character states (Idle, Run, Jump, Attack) where the same state chain is repeated in `Update`, `OnHit`, and `Animate`, and new states keep being added.

**❌ Bad**: the chain below is copied into each of the three methods.
```csharp
if (state == "Idle")
{
	PlayIdle();
}
else if (state == "Run")
{
	PlayRun();
}
```

**✅ Good**:
```csharp
public abstract class State
{
	#region Public Functions
	public abstract void Enter();
	public abstract void Tick();
	public abstract void Exit();
	#endregion
}

public class IdleState : State
{
	#region Public Functions
	public override void Enter() { }
	public override void Tick() { }
	public override void Exit() { }
	#endregion
}
```

## Singleton and Dependency Rules
Read `Ownership` in the Project Settings section of the project's CLAUDE.md.

**Team projects** (`Ownership: team`, or the field is missing):
- Cross-block access through existing manager/system singletons (`.Instance`) is accepted, not a violation.
- Do not refactor areas owned by others or by the architect.
- Do not introduce DI frameworks or a service locator unless asked.
- Before adding new global state, check whether an existing manager should own it.

**Personal projects** (`Ownership: personal`): follow dependency inversion. Inject dependencies through `Init()` or constructor parameters, and avoid adding new singletons.
