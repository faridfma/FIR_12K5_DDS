library ieee;
use ieee.std_logic_1164.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
use ieee.numeric_std.all;

Library UNISIM;
use UNISIM.vcomponents.all;

entity FIR_TopLevel is
port (
   clk_p       : in  STD_LOGIC;
   clk_n       : in  STD_LOGIC;
 
   reset       : in  std_logic;                -- Reset signal
   
   FIR_Out     : out std_logic_vector(15 downto 0)
); 
end FIR_TopLevel;

architecture Behavioral of FIR_TopLevel is

signal clk                : std_logic := '0';
signal clk_aux            : std_logic := '0';

signal Clk_6p25MHz        : std_logic := '0'; 
signal Clk_100MHz         : std_logic := '0'; 
signal lockedSig          : std_logic := '0'; 

signal DDS_data_tvalid_out : std_logic := '0'; 
signal DDS_data_tdata_out  : std_logic_vector(15 DOWNTO 0); 

signal clockcounter : integer range 0 to 4;
signal FIR_sample_valid_in     : std_logic := '0';       -- Sample valid input signal
signal s_axis_data_tready_Sig  : STD_LOGIC;
signal m_axis_data_tvalid_Sig  : STD_LOGIC;
signal m_axis_data_tdata_Sig   : STD_LOGIC_VECTOR(39 DOWNTO 0); 
   
component clk_wiz_0
port
 (
  clk_out1          : out    std_logic;
  clk_out2          : out    std_logic;

  locked            : out    std_logic;
  clk_in1           : in     std_logic
 );
end component;

component DDS_Sweep
port (
   clk             : in std_logic := '0';  --system cock running at 399.68MHz
   reset           : in std_logic; 

   DDS_data_tvalid : OUT STD_LOGIC;
   DDS_data_tdata  : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
); 
end component;

COMPONENT fir_compiler_0
  PORT (
    aclk : IN STD_LOGIC;
    s_axis_data_tvalid : IN STD_LOGIC;
    s_axis_data_tready : OUT STD_LOGIC;
    s_axis_data_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
    m_axis_data_tvalid : OUT STD_LOGIC;
    m_axis_data_tdata : OUT STD_LOGIC_VECTOR(39 DOWNTO 0)
  );
END COMPONENT;
  
begin


-- Instantiate the differential clock buffer
ibufds_inst : IBUFDS
   port map (
    I  => clk_p,
    IB => clk_n,
    O  => clk_aux --125MHz
);


-- Global Clock Buffer
clk_buf : BUFG port map (
    I => clk_aux,
    O => clk
);

ClockWiZ: clk_wiz_0
   port map ( 
   clk_out1 => Clk_6p25MHz,
   clk_out2 => Clk_100MHz,
              
   locked => lockedSig,

   clk_in1 => clk
 );
 
DDS_Inst: DDS_Sweep
port map(
   clk             => Clk_100MHz, 
   reset           => reset,

   DDS_data_tvalid => DDS_data_tvalid_out, 
   DDS_data_tdata  => DDS_data_tdata_out
); 

FIR_IPcore: fir_compiler_0
  PORT MAP (
    aclk => Clk_100MHz,
    s_axis_data_tvalid => FIR_sample_valid_in,
    s_axis_data_tready => s_axis_data_tready_Sig,
    s_axis_data_tdata => DDS_data_tdata_out,
    m_axis_data_tvalid => m_axis_data_tvalid_Sig,
    m_axis_data_tdata => m_axis_data_tdata_Sig
  );

FIR_Out <= m_axis_data_tdata_Sig(39 downto 24); 


process(Clk_6p25MHz,reset)
variable index: integer:= 0; 
begin
     if(reset='1') then
         clockcounter<=0;
         FIR_sample_valid_in<='0';
     elsif(rising_edge(Clk_6p25MHz)) then
         clockcounter <=clockcounter+1;
             if (clockcounter=3) then
                 FIR_sample_valid_in <='1'; 
                 clockcounter<=0; 
             else
                 FIR_sample_valid_in <='0'; 
             end if;
     end if; 
end process;


end Behavioral;