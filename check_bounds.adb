--  Edge probe: clocks of equal length but different index bounds (1..3 vs 2..4) are legal Vector_Clock values.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with Vector_Clocks; use Vector_Clocks;
procedure Check_Bounds is
   A : constant Vector_Clock (1 .. 3) := [1, 2, 3];
   B : constant Vector_Clock (2 .. 4) := [1, 2, 4];
   Ok : Boolean := False;
begin
   begin
      Ok := (A <= B) and then not (B <= A) and then not Are_Concurrent (A, B);
   exception when others => Put_Line ("exception raised by <=, Are_Concurrent"); end;
   Put_Line ("A <= B and A /= B expected True, got " & Boolean'Image (Ok));
   if not Ok then Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure); end if;
end Check_Bounds;
