# Міграції бази даних

Тут розміщуються класи FluentMigrator. Кожен клас має мати атрибут `Migration` з унікальною монотонно зростаючою версією та реалізовувати методи `Up` і `Down`.

Для спільних назв таблиць використовуйте `Constants/DatabaseTableNames.cs`, а для початкових даних зі змінних середовища — `Constants/EnvironmentVariableNames.cs` і `SharedKernel.Configuration.EnvironmentVariables`.
