--  Property check of Vector_Clocks (seed 1618). Reference causality = transitive closure of the event graph
--  (program order + send->receive edges), computed independently of vector clocks.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with Vector_Clocks; use Vector_Clocks;
procedure Check_Vector_Clocks is

   --  Deterministic 64-bit LCG (Knuth MMIX constants), seed 1618
   type U64 is mod 2**64;
   Rng_State : U64 := 1618;
   function Rand (N : Positive) return Natural is
   begin
      Rng_State := Rng_State * 6364136223846793005 + 1442695040888963407;
      return Natural ((Rng_State / 2**33) mod U64 (N));
   end Rand;
   P : constant := 4;
   Max_Ev : constant := 40;
   Fails, Pairs, Runs : Natural := 0;
begin
   for Run in 1 .. 300 loop
      declare
         Nodes : array (1 .. P) of Process_Node (P);
         Clk   : array (1 .. Max_Ev) of Vector_Clock (1 .. P);
         Reach : array (1 .. Max_Ev, 1 .. Max_Ev) of Boolean := [others => [others => False]];
         N     : Natural := 0;
         Last  : array (1 .. P) of Natural := [others => 0];
         type Pend is record M : Vector_Clock (1 .. P); Src_Ev : Positive; To : Positive; end record;
         Q : array (1 .. Max_Ev) of Pend; QN : Natural := 0;
         procedure New_Ev (I : Positive) is
         begin
            N := N + 1; Clk (N) := Nodes (I).Clock;
            if Last (I) /= 0 then Reach (Last (I), N) := True; end if;
            Last (I) := N;
         end New_Ev;
      begin
         for I in 1 .. P loop Setup (Nodes (I), I); end loop;
         while N < Max_Ev - 1 loop
            declare I : constant Positive := 1 + Rand (P); K : constant Natural := Rand (3);
            begin
               if K = 0 or else (K = 2 and then QN = 0) then
                  Internal_Event (Nodes (I)); New_Ev (I);
               elsif K = 1 then
                  declare M : constant Vector_Clock := Send_Message (Nodes (I));
                  begin
                     New_Ev (I); QN := QN + 1;
                     Q (QN) := (M, N, 1 + (I + Rand (P - 1)) mod P);
                  end;
               else
                  declare J : constant Positive := 1 + Rand (QN); Pm : constant Pend := Q (J);
                  begin
                     Q (J) := Q (QN); QN := QN - 1;
                     Receive_Message (Nodes (Pm.To), Pm.M); New_Ev (Pm.To);
                     Reach (Pm.Src_Ev, N) := True;
                  end;
               end if;
            end;
         end loop;
         for K in 1 .. N loop for A in 1 .. N loop for B in 1 .. N loop   --  Warshall closure
            if Reach (A, K) and then Reach (K, B) then Reach (A, B) := True; end if;
         end loop; end loop; end loop;
         Runs := Runs + 1;
         for A in 1 .. N loop for B in 1 .. N loop
            if A /= B then
               Pairs := Pairs + 1;
               if (Clk (A) < Clk (B)) /= Reach (A, B) then Fails := Fails + 1; end if;
               if Are_Concurrent (Clk (A), Clk (B)) /= (not Reach (A, B) and not Reach (B, A)) then Fails := Fails + 1; end if;
               if (Clk (A) <= Clk (B)) /= (Reach (A, B) or else Clk (A) = Clk (B)) then Fails := Fails + 1; end if;
            end if;
         end loop; end loop;
      end;
   end loop;
   if Fails > 0 then Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure); end if;
   Put_Line ("runs" & Natural'Image (Runs) & " event pairs" & Natural'Image (Pairs) & " violations" & Natural'Image (Fails));
end Check_Vector_Clocks;
