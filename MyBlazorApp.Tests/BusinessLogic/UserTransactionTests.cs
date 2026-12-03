using MyBlazorApp.DatabaseModel;
using FluentAssertions;
using Xunit;

namespace MyBlazorApp.Tests.BusinessLogic;

public class UserTransactionTests
{
    [Fact]
    public void User_Transactions_ShouldBe_IndependentForEachUser()
    {
        // Arrange
        var firstUser = new User { Id = 1, Name = "John Doe" };
        var secondUser = new User { Id = 2, Name = "Jane Smith" };

        var transaction = new Transaction
        {
            Id = 1,
            UserId = firstUser.Id,
            Amount = 500m
        };

        // Act
        firstUser.Transactions.Add(transaction);

        // Assert
        firstUser.Transactions.Should().HaveCount(1);
        firstUser.Transactions.Should().Contain(transaction);
        secondUser.Transactions.Should().BeEmpty();
    }
}