# Unity Style Guide

## Naming Conventions

### General Rules
| Type | Format | Example |
|------|--------|---------|
| Classes | PascalCase | `PlayerController` |
| Methods | PascalCase | `CalculateDamage` |
| Properties | PascalCase | `Health` |
| Public Fields | PascalCase | `MaxSpeed` |
| Protected/Private/Internal Fields | _camelCase | `_currentHealth` |
| Parameters | camelCase | `targetPosition` |
| Local Variables | camelCase | `distance` |
| Interfaces | IPascalCase | `IDamageable` |
| Enums | PascalCase | `WeaponType` |
| Constants | PascalCase | `MaxPlayers` |
| Static Readonly | PascalCase | `DefaultConfig` |
| Events | PascalCase | `OnPlayerDied` |

### Unity Specifics
- **Boolean Properties**: Prefix with `Is`, `Has`, `Can`.
  - ✅ `IsAlive`, `HasWeapon`, `CanJump`
  - ❌ `Alive`, `Weapon`, `Jump`
- **Callback Methods**: Prefix with `On`.
  - ✅ `OnCollisionEnter`, `OnDataReceived`

## File Structure

### Standard Class Layout
Member order, `#region` blocks, and field ordering are defined in `my-csharp-rules` (authoritative). The example below illustrates that layout.

```csharp
public class PlayerHealth : MonoBehaviour
{
	#region Delegates
	public event System.Action OnDied;
	#endregion

	#region Fields

	[SerializeField]
	private float _regenRate = 5f;
	[SerializeField]
	private Image _healthBar;

	private const float MaxHp = 100f;

	#endregion

	#region Properties
	public float CurrentHealth { get; private set; }
	public bool IsDead => CurrentHealth <= 0;
	#endregion

	#region Public Functions
	public void TakeDamage(float amount)
	{
		CurrentHealth -= amount;
		if (IsDead)
		{
			OnDied?.Invoke();
		}
	}
	#endregion

	#region Unity Lifecycle
	private void Awake()
	{
		CurrentHealth = MaxHp;
	}

	private void Update()
	{
		RegenerateHealth();
	}
	#endregion

	#region Private Functions
	private void RegenerateHealth()
	{
		CurrentHealth = Mathf.Min(CurrentHealth + _regenRate * Time.deltaTime, MaxHp);
		_healthBar.fillAmount = CurrentHealth / MaxHp;
	}
	#endregion
}
```

## Formatting

- **Braces**: Always on new lines (Allman style).
- **Indentation**: Use Tabs (width: 4). Do NOT use spaces.
- **Line Endings**: CRLF (Windows format).
- **Encoding**: UTF-8 without BOM, always; remove an existing BOM when editing a file.

### Serialization
- **Avoid Public Fields**: Do not use `public` fields just to show them in Inspector.
- **Use SerializeField**: Use `[SerializeField] private` to enforce encapsulation while allowing Inspector editing.

```csharp
// ❌ Bad
public float Speed = 10f;

// ✅ Good
[SerializeField]
private float _speed = 10f;
```

## Comments & Documentation

- **Inline**: Use `//` for explanations of complex logic (why, not what).
- **No Emoji**: Strictly forbidden in comments and code.
