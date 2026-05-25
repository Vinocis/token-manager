defmodule TokenManager.UsersTest do
  use TokenManager.DataCase, async: true

  alias TokenManager.Users

  describe "get/1" do
    test "returns user when it exists" do
      {:ok, user} = Users.create(Ecto.UUID.generate())
      assert {:ok, found} = Users.get(user.id)
      assert found.id == user.id
    end

    test "returns error when user does not exist" do
      assert {:error, :not_found} = Users.get(Ecto.UUID.generate())
    end
  end

  describe "create/1" do
    test "creates a user with the given id" do
      user_id = Ecto.UUID.generate()
      assert {:ok, user} = Users.create(user_id)
      assert user.id == user_id
    end

    test "returns error when user already exists" do
      user_id = Ecto.UUID.generate()
      Users.create(user_id)
      assert {:error, changeset} = Users.create(user_id)
      assert errors_on(changeset).id != nil
    end
  end
end
