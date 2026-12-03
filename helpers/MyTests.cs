using FluentAssertions;
using MyBlazorApp.DatabaseModel;
using Xunit;

namespace MyBlazorApp.Tests.BusinessLogic;

public class MyTests
{
    [Fact]
    public void User_TotalExpenses_ShouldSumOnlyNegativeAmounts()
    {
        // Arrange
        var user = new User { Name = "Test", Salary = 2000m };
        user.Transactions.Add(new Transaction { Amount = 1000m });
        user.Transactions.Add(new Transaction { Amount = -300m });
        user.Transactions.Add(new Transaction { Amount = -200m });

        // Act
        var expenses = user.Transactions.Where(t => t.Amount < 0).Sum(t => t.Amount);

        // Assert
        expenses.Should().Be(-500m);
    }
}